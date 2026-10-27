{
  qwen = {
    family = "qwen";
    quant = "IQ3_XXS";
    serverName = "qwen3.8-flash-next-iq3_xxs";
    displayName = "Qwen3.8 Flash Next IQ3_XXS";
    context = 131072;
    output = 16384;
  };

  parakeet = {
    directory = "parakeet-ultra-int8-b4508be0";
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
