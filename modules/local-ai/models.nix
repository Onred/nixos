{
  qwen = {
    family = "qwen";
    quant = "IQ3_XXS";
    serverName = "qwen3.8-flash-next-iq3_xxs";
    displayName = "Qwen3.8 Flash Next IQ3_XXS";
    context = 131072;
    output = 16384;
  };

  # NVIDIA Parakeet Unified EN 0.6B (TDT v3 family), English-only, cache-aware
  # streaming export in the layout voxtype's `parakeet-unified-en-0.6b` expects.
  # Pinned per file at the revisions HEAD reported on 2026-10-27; the hashes are
  # the Hugging Face LFS oids (plain SHA-256 of the resolved file).
  #
  # The *.int8.onnx set is used instead of the fp16 set: 663 MB instead of
  # 2.66 GB, and parakeet-rs prefers the quantised encoder/decoder automatically
  # when they are what the directory contains.
  parakeet = {
    baseUrl = "https://huggingface.co/bobNight/parakeet-unified-en-0.6b-onnx/resolve/main";
    files = [
      {
        name = "encoder.int8.onnx";
        sha256 = "c81adfab77634e00c1668a221a14f244c5fb3409e7c14eeebaf6ac963425910f";
      }
      {
        name = "encoder.int8.onnx.data";
        sha256 = "3d54dd04646c15677bd2844a84df3770b12cc1ce183481f7b6e0def31c92114a";
      }
      {
        name = "decoder_joint.int8.onnx";
        sha256 = "7f76ad5f35035f25630075699c6c942a2c0c05ff42cb398f966f3c256d148e1e";
      }
      {
        name = "tokenizer.model";
        sha256 = "07d4e5a63840a53ab2d4d106d2874768143fb3fbdd47938b3910d2da05bfb0a9";
      }
      {
        # Plain git file, not LFS, so this one is a locally computed SHA-256.
        name = "vocab.txt";
        sha256 = "ae61c9b743cb47c04ce6fb130444210646ed0f40c953c77ee1855185960af94f";
      }
    ];
  };
}
