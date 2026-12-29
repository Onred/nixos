let
  parakeetRev = "b4508be0373bcd39598369c1473454f826b71815";

  flashOptions = ''
    --env KV=int8
    --env 'STRATA_SET=vram-reserve-mib=2048 resident-experts=true'
  '';

  qwen4Options = ''
    --env KV=int8
    --env STRATA_SET=vram-reserve-mib=2048
  '';
in
{
  context = 131072;
  output = 16384;

  strata = {
    qwen-flash = {
      name = "Qwen3.8 Flash Next IQ3_XXS";
      family = "qwen";
      quant = "IQ3_XXS";
      serverName = "qwen3.8-flash-next-iq3_xxs";
      options = flashOptions;
    };

    qwen4 = {
      name = "Qwen4 35B A3B Balanced";
      family = "qwen4-35b-a3b";
      quant = "Balanced";
      serverName = "qwen4-35b-a3b-balanced";
      options = qwen4Options;
    };

    qwen4-compact = {
      name = "Qwen4 35B A3B Compact";
      family = "qwen4-35b-a3b";
      quant = "Compact";
      serverName = "qwen4-35b-a3b-compact";
      options = qwen4Options;
    };

    inkling = {
      name = "Inkling 2 Mini SQ-20";
      family = "inkling-2-mini";
      quant = "SQ-20";
      serverName = "inkling-2-mini-sq-20";
    };

    ornith = {
      name = "Ornith 1.5 35B A3B Q4_K_M";
      family = "ornith";
      quant = "Q4_K_M";
      serverName = "ornith-1.5-35b-a3b-q4_k_m";
    };

    qwen36 = {
      name = "Qwen3.6 35B A3B UD-Q4_K_XL";
      family = "qwen36";
      quant = "UD-Q4_K_XL";
      serverName = "qwen3.6-35b-a3b-ud-q4_k_xl";
    };

    swift = {
      name = "Swift 1.5 IQ3_XXS";
      family = "swift";
      quant = "IQ3_XXS";
      serverName = "swift-1.5-iq3_xxs";
      options = flashOptions;
    };

    coder = {
      name = "Qwen3.8 Flash Next Coder IQ1_M";
      family = "coder";
      quant = "IQ1_M";
      serverName = "qwen3.8-flash-next-coder-iq1_m";
      options = flashOptions;
    };

    glimmer = {
      name = "Meta Muse Glimmer 1.5 30B IQ3_S";
      family = "glimmer";
      quant = "GSQ-RCO-IQ3_S";
      serverName = "glimmer-gsq-rco-iq3_s";
    };

    mistral-nano = {
      name = "Mistral 5 NemoChonk Nano Compact";
      family = "nemochonk";
      quant = "Compact";
      serverName = "nemochonk-compact";
    };
  };

  parakeet = {
    directory = "parakeet-ultra-int8-${builtins.substring 0 8 parakeetRev}";
    baseUrl = "https://huggingface.co/marcosremar2/parakeet-ultra-onnx/resolve/${parakeetRev}";
    hashes = {
      "encoder-model.int8.onnx" = "291fa5678048c8ee3007a5995fa9e817213fdb2e3d60ea8fed549dbeb154b33b";
      "decoder_joint-model.int8.onnx" = "667ffde2242a560923cba6bc7f69ef03d736f8a36ca9588f2e6f9fa818cf2fc1";
      "vocab.txt" = "d58544679ea4bc6ac563d1f545eb7d474bd6cfa467f0a6e2c1dc1c7d37e3c35d";
    };
  };
}
