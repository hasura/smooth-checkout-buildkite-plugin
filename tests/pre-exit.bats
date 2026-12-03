#!/usr/bin/env bats
load '/usr/local/lib/bats/load.bash'

setup() {
  TEST_TMPDIR="$(mktemp -d)"
  export BUILDKITE_BUILD_CHECKOUT_PATH="$TEST_TMPDIR/checkout"
  mkdir -p "$BUILDKITE_BUILD_CHECKOUT_PATH"
}

teardown() {
  rm -rf "$TEST_TMPDIR"
  unset BUILDKITE_BUILD_CHECKOUT_PATH
  unset BUILDKITE_PLUGIN_SMOOTH_CHECKOUT_DELETE_CHECKOUT
  unset BUILDKITE_PLUGIN_SMOOTH_CHECKOUT_SKIP_CHECKOUT
}

@test "pre-exit does nothing when delete_checkout is not true" {
  touch "$BUILDKITE_BUILD_CHECKOUT_PATH/file.txt"

  run "$PWD/hooks/pre-exit"

  assert_success
  assert [ -f "$BUILDKITE_BUILD_CHECKOUT_PATH/file.txt" ]
}

@test "pre-exit does nothing when skip_checkout is true" {
  export BUILDKITE_PLUGIN_SMOOTH_CHECKOUT_DELETE_CHECKOUT=true
  export BUILDKITE_PLUGIN_SMOOTH_CHECKOUT_SKIP_CHECKOUT=true
  touch "$BUILDKITE_BUILD_CHECKOUT_PATH/file.txt"

  run "$PWD/hooks/pre-exit"

  assert_success
  assert [ -f "$BUILDKITE_BUILD_CHECKOUT_PATH/file.txt" ]
}

@test "pre-exit succeeds when checkout directory does not exist" {
  export BUILDKITE_PLUGIN_SMOOTH_CHECKOUT_DELETE_CHECKOUT=true
  rm -rf "$BUILDKITE_BUILD_CHECKOUT_PATH"

  run "$PWD/hooks/pre-exit"

  assert_success
  assert_output --partial "Checkout directory does not exist"
}

@test "pre-exit empties checkout contents including dotfiles while keeping the directory" {
  export BUILDKITE_PLUGIN_SMOOTH_CHECKOUT_DELETE_CHECKOUT=true
  mkdir -p "$BUILDKITE_BUILD_CHECKOUT_PATH/.git/objects"
  mkdir -p "$BUILDKITE_BUILD_CHECKOUT_PATH/sub dir"
  touch "$BUILDKITE_BUILD_CHECKOUT_PATH/file.txt"
  touch "$BUILDKITE_BUILD_CHECKOUT_PATH/.env"
  touch "$BUILDKITE_BUILD_CHECKOUT_PATH/-leading-dash"
  touch "$BUILDKITE_BUILD_CHECKOUT_PATH/sub dir/nested.txt"

  run "$PWD/hooks/pre-exit"

  assert_success
  assert_output --partial "Cleanup completed successfully."
  assert [ -d "$BUILDKITE_BUILD_CHECKOUT_PATH" ]
  assert [ -z "$(ls -A "$BUILDKITE_BUILD_CHECKOUT_PATH")" ]
}

@test "pre-exit removes symlinks inside checkout without deleting their targets" {
  export BUILDKITE_PLUGIN_SMOOTH_CHECKOUT_DELETE_CHECKOUT=true
  mkdir -p "$TEST_TMPDIR/outside"
  touch "$TEST_TMPDIR/outside/keep.txt"
  ln -s "$TEST_TMPDIR/outside" "$BUILDKITE_BUILD_CHECKOUT_PATH/linked"

  run "$PWD/hooks/pre-exit"

  assert_success
  assert [ -d "$BUILDKITE_BUILD_CHECKOUT_PATH" ]
  assert [ -z "$(ls -A "$BUILDKITE_BUILD_CHECKOUT_PATH")" ]
  assert [ -f "$TEST_TMPDIR/outside/keep.txt" ]
}

@test "pre-exit leaves checkout directory ready for subsequent git clone" {
  export BUILDKITE_PLUGIN_SMOOTH_CHECKOUT_DELETE_CHECKOUT=true
  mkdir -p "$BUILDKITE_BUILD_CHECKOUT_PATH/.git"
  touch "$BUILDKITE_BUILD_CHECKOUT_PATH/README.md"

  run "$PWD/hooks/pre-exit"

  assert_success
  assert [ -d "$BUILDKITE_BUILD_CHECKOUT_PATH" ]
  assert [ -z "$(ls -A "$BUILDKITE_BUILD_CHECKOUT_PATH")" ]

  # Verify a subsequent process can still use the checkout path as its cwd
  run bash -c "cd '$BUILDKITE_BUILD_CHECKOUT_PATH' && pwd"
  assert_success
}
