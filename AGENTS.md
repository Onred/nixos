# Design preferences

These are preferences, open to discussion and revision.

- Prefer simplicity and readability over brevity or cleverness.
- Prefer sensible defaults over explicitly declaring every setting.
- Reproducibility is welcome, but isn't the primary goal.
- Keep system configuration in NixOS and selected personal configuration
  in standalone Home Manager. Leave GUI preferences GUI-configurable.
- Prefer existing tools and native functionality over custom scripts.
- Keep shell scripts in separate files. Group related files by module.
- This is a personal workstation. Avoid unnecessary portability,
  abstractions and defensive checks.
- Document decisions and custom workflows that aren't obvious from
  the configuration. Avoid duplicating upstream documentation.
- Challenge unnecessary complexity, including suggestions from me.
