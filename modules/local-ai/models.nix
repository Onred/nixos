let
  versions = (builtins.fromJSON (builtins.readFile ./versions.lock.json)).data;
in
{
  qwen = {
    family = "qwen";
    quant = "IQ3_XXS";
    serverName = "qwen3.8-flash-next-iq3_xxs";
    displayName = "Qwen3.8 Flash Next IQ3_XXS";
    context = 131072;
    output = 16384;
    # Selected source for manual provisioning; Strata still manages its downloads.
    baseUrl = versions.qwen.version;
  };

  parakeet = {
    hashes = {
      "encoder-model.int8.onnx" = "291fa5678048c8ee3007a5995fa9e817213fdb2e3d60ea8fed549dbeb154b33b";
      "decoder_joint-model.int8.onnx" = "667ffde2242a560923cba6bc7f69ef03d736f8a36ca9588f2e6f9fa818cf2fc1";
      "vocab.txt" = "d58544679ea4bc6ac563d1f545eb7d474bd6cfa467f0a6e2c1dc1c7d37e3c35d";
    };
    directory = "parakeet-ultra-int8-b4508be0";
    baseUrl = "https://huggingface.co/marcosremar2/parakeet-ultra-onnx/resolve/${versions.parakeet.version}";
  };
}
