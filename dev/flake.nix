{
  description = "Dependencies for development purposes";

  inputs.dev-flake.url = "github:terlar/dev-flake";
  inputs.first-ci-kit = {
    url = "github:terlar/first-ci-kit";
    inputs.flake-parts.follows = "dev-flake/flake-parts";
  };

  outputs = _: { };
}
