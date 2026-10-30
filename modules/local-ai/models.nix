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
    # Change this only after provisioning a replacement model directory.
    directory = "parakeet-ultra-int8-b4508be0";
    baseUrl = "https://huggingface.co/marcosremar2/parakeet-ultra-onnx/resolve/${versions.parakeet.version}";
  };
}
