# TODO

## Persian voice cloning with MLX

Status: parked for a separate implementation phase. No model, Python runtime,
or resident service is installed by the current Swift application.

Target machine: Apple M4 Pro with 24 GB unified memory.

### Preferred path

- [ ] Use `mlx-community/MOSS-TTS-Nano-100M` as the first proof of concept.
  It is a roughly 100M-parameter MOSS-TTS-Nano build packaged for MLX, includes
  Persian among its supported languages, and is small enough for this machine.
  Source: <https://huggingface.co/mlx-community/MOSS-TTS-Nano-100M>
- [ ] Evaluate `nimaaaAI/MOSS-TTS-Nano-Persian` against the base MLX model.
  This Persian fine-tune is currently published as PyTorch weights, so first
  confirm that it can be converted without unsupported operators or quality
  loss. Do not assume it is already an MLX checkpoint.
  Source: <https://huggingface.co/nimaaaAI/MOSS-TTS-Nano-Persian>
- [ ] Evaluate `PersianML/gooya-0.1` only as an experimental alternative. Its
  model card reports good Persian pronunciation but imperfect voice cloning;
  keep it behind the preferred MOSS baseline until locally verified.
  Source: <https://huggingface.co/PersianML/gooya-0.1>
- [ ] Follow the upstream MOSS implementation and MLX support rather than
  maintaining a local fork unless conversion requires a narrowly scoped patch.
  Source: <https://github.com/OpenMOSS/MOSS-TTS-Nano>

### Proof-of-concept checklist

- [ ] Create an isolated, reproducible Python environment; do not install
  packages into the system Python.
- [ ] Download model files only after explicit approval because they are
  persistent and may occupy roughly 0.8–1.5 GB with the audio tokenizer and
  runtime assets.
- [ ] Use a clean, consented WAV reference. Benchmark 5-, 10-, and 15-second
  samples and record whether the model also requires the exact transcript.
- [ ] Generate the same short Persian test paragraph with every candidate and
  compare intelligibility, speaker similarity, first-run latency, warm latency,
  and artifacts.
- [ ] Measure actual peak unified memory with the model loaded and during
  generation. The planning estimate for MOSS Nano is 2–4 GB; replace this
  estimate with measured results from the target Mac.
- [ ] Test punctuation, نیم‌فاصله, Persian and Latin digits, English words in
  Persian sentences, headings, lists, tables, JSON, and Python output from the
  existing speech preprocessor.
- [ ] Split long speech at semantic boundaries, synthesize bounded chunks, and
  join them without clipping, duplicated words, or large pauses.
- [ ] Confirm that repeated requests do not grow memory and that cancellation
  releases the model process and temporary audio files.

### Swift integration

- [ ] Introduce a speech-engine abstraction while keeping the current
  `AVSpeechSynthesizer` implementation as the default and fallback.
- [ ] Add an opt-in engine such as `--engine mlx-moss`; never silently switch
  existing users to a cloned voice.
- [ ] Start a local worker on demand, communicate over stdin/stdout with a
  versioned JSON protocol, and stop it when playback completes. Do not add an
  always-running daemon.
- [ ] Send preprocessed speech chunks to the worker and receive a WAV/PCM file
  plus timing/error metadata.
- [ ] Play generated audio through the existing panel and preserve pause, stop,
  cancellation, and the `1x`, `1.25x`, `1.5x`, and `2x` controls.
- [ ] Add settings for the reference-audio path and optional transcript without
  copying private voice samples into the repository.
- [ ] Fall back to Dariush with an actionable error if the MLX environment,
  model, or reference sample is unavailable.

### Safety, licensing, and acceptance criteria

- [ ] Require the user's own voice or explicit permission from the speaker.
  Never bundle or distribute another person's reference recording without
  authorization.
- [ ] Record each selected model's license and commercial-use restrictions
  before packaging or redistribution.
- [ ] Keep all inference local by default and document every file stored on
  disk.
- [ ] Add unit tests for protocol and chunking, an integration test with a stub
  worker, and an opt-in real-model smoke test.
- [ ] Consider the feature complete only when Persian output remains
  understandable for long structured input, cancellation is reliable, memory
  stays within the measured budget, and the Apple voice fallback still works.

### Not on the MLX path for now

- Chatterbox Persian is an MPS/PyTorch option, not the preferred MLX route.
- OuteTTS FP8 uses llama.cpp/Metal rather than the intended MLX stack.
- Apple's Dariush voice cannot be exported, fine-tuned, or used as open model
  weights; it remains the native fallback only.

