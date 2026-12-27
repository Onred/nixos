{ fullName, ... }:

{
  programs.git = {
    enable = true;
    package = null;

    settings.user = {
      name = fullName;
      email = "jared@onred.com";
    };
  };
}
