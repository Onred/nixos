{
  qwen = {
    family = "qwen";
    quant = "IQ3_XXS";
    serverName = "qwen3.8-flash-next-iq3_xxs";
    displayName = "Qwen3.8 Flash Next IQ3_XXS";
    context = 131072;
    output = 16384;
  };

  # Moondream Parakeet Ultra: a post-train of NVIDIA Parakeet TDT 0.6B v3 with the same
  # architecture, tokenizer, 0.6B parameters, 128-bin mel features and same output
  # conventions (punctuation, casing, numerals), so it is the same batch TDT family
  # voxtype loads, in the `encoder-model.*` / `decoder_joint-model.*` naming its batch
  # TDT loader looks for. Pinned at revision b4508be0 (2026-10-22) of marcosremar2's
  # ONNX int8 export; the two big hashes are the Hugging Face LFS oids (plain SHA-256 of
  # the resolved file), the small two are locally computed content hashes and match the
  # v3 export's byte-for-byte, because the tokenizer and feature config did not change.
  #
  # Why this one instead of istupakov's parakeet-tdt-0.6b-v3-int8 (670 MB):
  # - accuracy: published WER 6.26 -> 5.80 across the seven English Open ASR sets,
  #   6.72 -> 5.82 with MUSAN noise, 2.71 -> 1.94 on 10-20 minute TED-LIUM talks,
  #   11.62 -> 9.55 averaged over FLEURS' 25 languages.
  # - measured here: loads in 0.67 s against 0.86 s, 0.14 s of inference for 7.4 s of
  #   speech against 0.16 s, 3.9 s for 125 s against 4.8 s, 6.7 s for 188 s against 8.8 s.
  # - noise robustness, which is what actually shows up at a desk: on one sentence with
  #   rumble mixed in at 10 dB and 5 dB this model transcribes it exactly, where the v3
  #   int8 export gets 13 % and 17 % of the words wrong (`eyes` -> `eye`, `any more` ->
  #   `anymore`, `Phoebe` -> `Bhoe`/`B`). The v3 export is the aggressively compressed
  #   encoder; this one turns MatMul into per-channel QUInt8 MatMulInteger and leaves the
  #   convolutions in fp32, which costs 170 MB and is faster on this CPU.
  # - cost: 858 MB in the store against 670 MB, and 0.2-0.6 GiB more peak RAM on
  #   dictations longer than a minute (3.4 GiB at 188 s of audio).
  #
  # `parakeet-tdt-1.1b` and the rest of the older 1.1B family are not usable here: their
  # exports take 80-bin mel features, the batch TDT loader voxtype uses hardcodes 128, and
  # ONNX Runtime fails the first call with `Got: 128 Expected: 80`. They are also English
  # lowercase without punctuation. There is no ONNX export of the 11B model at all.
  parakeet = {
    baseUrl = "https://huggingface.co/marcosremar2/parakeet-ultra-onnx/resolve/b4508be0373bcd39598369c1473454f826b71815";
    files = [
      {
        name = "encoder-model.int8.onnx";
        sha256 = "291fa5678048c8ee3007a5995fa9e817213fdb2e3d60ea8fed549dbeb154b33b";
      }
      {
        name = "decoder_joint-model.int8.onnx";
        sha256 = "667ffde2242a560923cba6bc7f69ef03d736f8a36ca9588f2e6f9fa818cf2fc1";
      }
      {
        # Plain git files, not LFS, so these two are locally computed SHA-256s.
        name = "vocab.txt";
        sha256 = "d58544679ea4bc6ac563d1f545eb7d474bd6cfa467f0a6e2c1dc1c7d37e3c35d";
      }
      {
        name = "config.json";
        sha256 = "666903c76b9798caf2c210afd4f6cd60b08a8dbf9800ec8d7a3bc0d2148ac466";
      }
    ];
  };
}
