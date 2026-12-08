#include <oboe/Oboe.h>
#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <memory>

extern "C" int32_t bs_audio_start();

namespace {
constexpr int kVoiceCount = 16;
constexpr int kDrumCount = 4;

struct DrumCommand { std::atomic<uint32_t> sequence{0}; std::atomic<float> velocity{0.8F}; };
constexpr double kPi = 3.14159265358979323846;

struct Voice {
  std::atomic<float> frequency{0.0F};
  std::atomic<float> gain{0.0F};
  std::atomic<bool> gate{false};
  double phase = 0.0;
  float envelope = 0.0F;
};

class BeatStudioAudio final : public oboe::AudioStreamDataCallback {
 public:
  oboe::DataCallbackResult onAudioReady(oboe::AudioStream*, void* audio_data, int32_t num_frames) override {
    auto* output = static_cast<float*>(audio_data);
    const int32_t channels = channels_.load(std::memory_order_relaxed);
    const double sample_rate = sample_rate_.load(std::memory_order_relaxed);
    const float master = master_gain_.load(std::memory_order_relaxed);
    const bool test = test_tone_.load(std::memory_order_relaxed);
    for (int32_t frame = 0; frame < num_frames; ++frame) {
      float mixed = 0.0F;
      if (test) {
        mixed += static_cast<float>(0.10 * std::sin(test_phase_));
        test_phase_ += 2.0 * kPi * 440.0 / sample_rate;
        if (test_phase_ >= 2.0 * kPi) test_phase_ -= 2.0 * kPi;
      }
      const float envelope_step = static_cast<float>(1.0 - std::exp(-1.0 / (sample_rate * 0.005)));
      for (int drum = 0; drum < kDrumCount; ++drum) {
        const uint32_t command = drums_[drum].sequence.load(std::memory_order_relaxed);
        if (command != drum_sequence_[drum]) {
          drum_sequence_[drum] = command;
          drum_envelope_[drum] = drums_[drum].velocity.load(std::memory_order_relaxed);
          drum_phase_[drum] = 0.0;
        }
        if (drum_envelope_[drum] > 0.0001F) {
          const double t = drum_phase_[drum];
          if (drum == 0) {
            const double frequency = 48.0 + 110.0 * std::exp(-t * 35.0);
            mixed += static_cast<float>(std::sin(2.0 * kPi * frequency * t) * drum_envelope_[drum] * 0.65);
            drum_envelope_[drum] *= 0.9990F;
          } else {
            noise_state_[drum] = noise_state_[drum] * 1664525U + 1013904223U;
            const float noise = (static_cast<float>((noise_state_[drum] >> 8) & 0xFFFFU) / 32768.0F) - 1.0F;
            const float tone = static_cast<float>(std::sin(2.0 * kPi * (drum == 1 ? 180.0 : 7000.0) * t));
            mixed += (drum == 1 ? noise * 0.7F + tone * 0.3F : noise) * drum_envelope_[drum] * (drum == 1 ? 0.30F : 0.16F);
            drum_envelope_[drum] *= drum == 3 ? 0.99955F : 0.9975F;
          }
          drum_phase_[drum] += 1.0 / sample_rate;
        }
      }
      for (auto& voice : voices_) {
        const bool gate = voice.gate.load(std::memory_order_relaxed);
        const float target = gate ? voice.gain.load(std::memory_order_relaxed) : 0.0F;
        voice.envelope += (target - voice.envelope) * envelope_step;
        if (voice.envelope < 0.00001F) { voice.envelope = 0.0F; continue; }
        const float frequency = voice.frequency.load(std::memory_order_relaxed);
        mixed += static_cast<float>(std::sin(voice.phase)) * voice.envelope;
        voice.phase += 2.0 * kPi * frequency / sample_rate;
        if (voice.phase >= 2.0 * kPi) voice.phase -= 2.0 * kPi;
      }
      mixed = std::clamp(mixed * master, -0.95F, 0.95F);
      const float cutoff = 350.0F + filter_amount_.load(std::memory_order_relaxed) * 11500.0F;
      const float alpha = 1.0F - std::exp(-2.0F * static_cast<float>(kPi) * cutoff / static_cast<float>(sample_rate));
      lowpass_state_ += alpha * (mixed - lowpass_state_);
      const float dry = mixed * (1.0F - filter_amount_.load(std::memory_order_relaxed) * 0.45F) + lowpass_state_ * filter_amount_.load(std::memory_order_relaxed) * 0.45F;
      const int32_t delay_samples = std::clamp(static_cast<int32_t>(sample_rate * 0.22), 1, static_cast<int32_t>(delay_buffer_.size()));
      const float delayed = delay_buffer_[delay_index_];
      delay_buffer_[delay_index_] = dry + delayed * 0.28F;
      delay_index_ = (delay_index_ + 1) % delay_samples;
      const float output_sample = std::clamp(dry + delayed * delay_amount_.load(std::memory_order_relaxed) * 0.55F, -0.98F, 0.98F);
      for (int32_t channel = 0; channel < channels; ++channel) {
        output[frame * channels + channel] = output_sample;
      }
    }
    return oboe::DataCallbackResult::Continue;
  }

  void setStreamFormat(int32_t rate, int32_t channels) {
    sample_rate_.store(rate, std::memory_order_relaxed);
    channels_.store(channels, std::memory_order_relaxed);
  }

  std::array<Voice, kVoiceCount> voices_;
  std::array<DrumCommand, kDrumCount> drums_;
  std::array<uint32_t, kDrumCount> drum_sequence_{};
  std::array<float, kDrumCount> drum_envelope_{};
  std::array<double, kDrumCount> drum_phase_{};
  std::array<uint32_t, kDrumCount> noise_state_{0x12345678U, 0x87654321U, 0xA5A5A5A5U, 0x5A5A5A5AU};
  std::atomic<float> master_gain_{0.7F};
  std::atomic<float> filter_amount_{0.0F};
  std::atomic<float> delay_amount_{0.0F};
  std::atomic<bool> test_tone_{false};

 private:
  std::atomic<int32_t> sample_rate_{48000};
  std::atomic<int32_t> channels_{2};
  double test_phase_ = 0.0;
  float lowpass_state_ = 0.0F;
  std::array<float, 96000> delay_buffer_{};
  int32_t delay_index_ = 0;
};

std::shared_ptr<oboe::AudioStream> stream;
BeatStudioAudio callback;
std::atomic<bool> running{false};
}  // namespace

extern "C" int32_t bs_audio_start() {
  if (running.load(std::memory_order_acquire)) return 0;
  oboe::AudioStreamBuilder builder;
  builder.setDirection(oboe::Direction::Output)
      ->setPerformanceMode(oboe::PerformanceMode::LowLatency)
      ->setSharingMode(oboe::SharingMode::Exclusive)
      ->setFormat(oboe::AudioFormat::Float)
      ->setChannelCount(oboe::ChannelCount::Stereo)
      ->setDataCallback(&callback);
  const auto result = builder.openStream(stream);
  if (result != oboe::Result::OK || !stream) return static_cast<int32_t>(result);
  callback.setStreamFormat(stream->getSampleRate(), stream->getChannelCount());
  const auto started = stream->requestStart();
  if (started != oboe::Result::OK) {
    stream->close();
    stream.reset();
    return static_cast<int32_t>(started);
  }
  running.store(true, std::memory_order_release);
  return 0;
}

extern "C" int32_t bs_audio_stop() {
  if (!stream) { running.store(false, std::memory_order_release); return 0; }
  callback.test_tone_.store(false, std::memory_order_relaxed);
  for (auto& voice : callback.voices_) voice.gate.store(false, std::memory_order_relaxed);
  const auto result = stream->requestStop();
  stream->close();
  stream.reset();
  running.store(false, std::memory_order_release);
  return static_cast<int32_t>(result);
}

extern "C" int32_t bs_audio_is_running() {
  return running.load(std::memory_order_acquire) ? 1 : 0;
}

extern "C" int32_t bs_audio_set_test_tone(int32_t enabled) {
  callback.test_tone_.store(enabled != 0, std::memory_order_relaxed);
  return 0;
}

extern "C" int32_t bs_audio_note_on(int32_t voice_index, int32_t midi_note, float velocity) {
  if (voice_index < 0 || voice_index >= kVoiceCount || midi_note < 0 || midi_note > 127) return -1;
  if (!running.load(std::memory_order_acquire)) {
    const int32_t result = bs_audio_start();
    if (result != 0) return result;
  }
  const float frequency = 440.0F * std::pow(2.0F, (static_cast<float>(midi_note) - 69.0F) / 12.0F);
  auto& voice = callback.voices_[static_cast<std::size_t>(voice_index)];
  voice.frequency.store(frequency, std::memory_order_relaxed);
  voice.gain.store(std::clamp(velocity, 0.0F, 1.0F) * 0.12F, std::memory_order_relaxed);
  voice.gate.store(true, std::memory_order_release);
  return 0;
}

extern "C" int32_t bs_audio_note_off(int32_t voice_index) {
  if (voice_index < 0 || voice_index >= kVoiceCount) return -1;
  callback.voices_[static_cast<size_t>(voice_index)].gate.store(false, std::memory_order_release);
  return 0;
}

extern "C" int32_t bs_audio_drum_trigger(int32_t drum_type, float velocity) {
  if (drum_type < 0 || drum_type >= kDrumCount) return -1;
  callback.drums_[static_cast<std::size_t>(drum_type)].velocity.store(std::clamp(velocity, 0.0F, 1.0F), std::memory_order_relaxed);
  callback.drums_[static_cast<std::size_t>(drum_type)].sequence.fetch_add(1, std::memory_order_release);
  if (!running.load(std::memory_order_acquire)) return bs_audio_start();
  return 0;
}

extern "C" int32_t bs_audio_set_effects(float filter_amount, float delay_amount) {
  callback.filter_amount_.store(std::clamp(filter_amount, 0.0F, 1.0F), std::memory_order_relaxed);
  callback.delay_amount_.store(std::clamp(delay_amount, 0.0F, 1.0F), std::memory_order_relaxed);
  return 0;
}

extern "C" int32_t bs_audio_set_master_gain(float gain) {
  callback.master_gain_.store(std::clamp(gain, 0.0F, 1.0F), std::memory_order_relaxed);
  return 0;
}
