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
      for (int32_t channel = 0; channel < channels; ++channel) {
        output[frame * channels + channel] = mixed;
      }
    }
    return oboe::DataCallbackResult::Continue;
  }

  void setStreamFormat(int32_t rate, int32_t channels) {
    sample_rate_.store(rate, std::memory_order_relaxed);
    channels_.store(channels, std::memory_order_relaxed);
  }

  std::array<Voice, kVoiceCount> voices_;
  std::atomic<float> master_gain_{0.7F};
  std::atomic<bool> test_tone_{false};

 private:
  std::atomic<int32_t> sample_rate_{48000};
  std::atomic<int32_t> channels_{2};
  double test_phase_ = 0.0;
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

extern "C" int32_t bs_audio_set_master_gain(float gain) {
  callback.master_gain_.store(std::clamp(gain, 0.0F, 1.0F), std::memory_order_relaxed);
  return 0;
}
