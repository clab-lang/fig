# Contributing

Use Nim 2 with ORC, SDL3 and SDL3_ttf development files. Keep public APIs idiomatic and resource ownership explicit.

Run the following checks from the repository root.

```sh
bash scripts/test.sh
bash scripts/examples.sh
bash scripts/install-smoke.sh
bash scripts/benchmark.sh
```

The example and test scripts use dummy SDL drivers by default. Test real display, input, audio and gamepad behavior on suitable hardware when changing those components.

Add regression tests for fixes and update the relevant documentation. Keep benchmark conditions and measurements with any performance claim. Preserve third-party license notices when updating vendored files.
