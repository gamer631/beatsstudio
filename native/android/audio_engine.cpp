#include <oboe/Oboe.h>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <memory>

namespace {
class BeatStudioAudio final : public oboe::AudioStreamDataCallback {
 public:
  oboe::DataCallbackResult onAudioReady(oboe::AudioStream*, void* audio_data, int32_t num_frames) override {
    auto* output = static_cast<float*>(audio_data);
    const int32_t channels = channels_.load(std::memory_order_relaxed);
    const double increment = 2.0 * kPi * 440.0 / sample_rate_.load(std::memory_order_relaxed);
    for (int32_t frame = 0; frame < num_frames; ++frame) {
      const float sample = static_cast<float>(0.12 * std::sin(phase_));
      phase_ += increment;
      if (phase_ >= 2.0 * kPi) phase_ -= 2.0 * kPi;
      for (int32_t channel = 0; channel < channels; ++channel) output[frame * channels + channel] = sample;
    }
    return oboe::DataCallbackResult::Continue;
  }
  void setStreamFormat(int32_t rate, int32_t channels) {
    sample_rate_.store(rate, std::memory_order_relaxed);
    channels_.store(channels, std::memory_order_relaxed);
  }
 private:
  static constexpr double kPi = 3.14159265358979323846;
  double phase_ = 0.0;
  std::atomic<int32_t> sample_rate_{48000};
  std::atomic<int32_t> channels_{2};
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
  const auto result = stream->requestStop();
  stream->close();
  stream.reset();
  running.store(false, std::memory_order_release);
  return static_cast<int32_t>(result);
}
extern "C" int32_t bs_audio_is_running() {
  return running.load(std::memory_order_acquire) ? 1 : 0;
}
