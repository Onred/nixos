{
  qwen = {
    family = "qwen";
    quant = "IQ3_XXS";
    serverName = "qwen3.8-flash-next-iq3_xxs";
    displayName = "Qwen3.8 Flash Next IQ3_XXS";
    context = 131072;
    output = 16384;
  };

  # NVIDIA Parakeet TDT 0.6B v3, multilingual (25 languages, automatic language
  # detection), quantised: the batch model voxtype loads as
  # `parakeet-tdt-0.6b-v3-int8`, in the `encoder-model.*` / `decoder_joint-model.*`
  # naming that its batch TDT loader looks for.
  # Pinned per file at the revisions HEAD reported on 2026-10-27; the big hashes
  # are the Hugging Face LFS oids (plain SHA-256 of the resolved file).
  #
  # The int8 set is 670 MB against 2.7 GB for the fp32 set, and it loads faster
  # (0.86 s against 1.2 s) while transcribing at the same speed on this CPU. The
  # encoder is the aggressive compressed export, which measurably loses words when
  # the audio is not clean: at 5 dB of rumble it reads 17 % of words wrong on a
  # test clip where the fp32 export and the parakeet-ultra int8 export read none.
  parakeet = {
    baseUrl = "https://huggingface.co/istupakov/parakeet-tdt-0.6b-v3-onnx/resolve/main";
    files = [
      {
        name = "encoder-model.int8.onnx";
        sha256 = "6139d2fa7e1b086097b277c7149725edbab89cc7c7ae64b23c741be4055aff09";
      }
      {
        name = "decoder_joint-model.int8.onnx";
        sha256 = "eea7483ee3d1a30375daedc8ed83e3960c91b098812127a0d99d1c8977667a70";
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
