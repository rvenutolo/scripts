setup() {
  load '../test_helper/common'
  # git_fixture's guards are args::check_* calls; common.bash sources only log.bash.
  # shellcheck disable=SC1091 # path resolved at runtime via SCRIPTS_DIR
  source "${SCRIPTS_DIR}/functions/args.bash"
  load '../test_helper/git_fixture'
  HOOK="${REPO_DIR}/.githooks/pre-commit"
  FIXTURE="${BATS_TEST_TMPDIR}/fixture"
  git_fixture::init "${FIXTURE}"
}

# A GitHub personal access token shape gitleaks always flags. Built at runtime so
# this file holds no literal token for the repo's own scan to find.
fake_token() {
  printf 'ghp_%s' 'a1B2c3D4e5a1B2c3D4e5a1B2c3D4e5a1B2c3'
}

# stage <path> <content> — write a file in the fixture and stage it.
stage() {
  local -r path="$1"
  local -r content="$2"
  printf '%s\n' "${content}" > "${FIXTURE}/${path}"
  git_fixture::run "${FIXTURE}" add -- "${path}"
}

# run_hook <hook> — run a hook the way git does: from the top of the work tree
# being committed.
run_hook() {
  local -r hook="$1"
  cd "${FIXTURE}" || return 1
  run "${hook}"
}

@test "--help exits 0 and prints help text" {
  run "${HOOK}" --help
  assert_success
  assert_output --partial 'gitleaks'
}

@test "a staged secret blocks the commit and names the bypass" {
  stage config.txt "token = $(fake_token)"
  run_hook "${HOOK}"
  assert_failure 1
  assert_output --partial 'leaks found: 1'
  assert_output --partial '--no-verify'
}

@test "a clean staged change passes" {
  stage notes.txt 'nothing secret here'
  run_hook "${HOOK}"
  assert_success
}

@test "nothing staged passes" {
  run_hook "${HOOK}"
  assert_success
}

@test "a secret in the work tree but not staged does not block the commit" {
  # Only what is about to be committed is scanned.
  stage notes.txt 'nothing secret here'
  printf 'token = %s\n' "$(fake_token)" > "${FIXTURE}/unstaged.txt"
  run_hook "${HOOK}"
  assert_success
}

@test "a failing devShell entry blocks the commit instead of passing" {
  # The hook takes .ci/in-devshell from its own repo, so a copy of the hook next
  # to a failing in-devshell stand-in exercises that path without touching nix.
  local -r fake_repo="${BATS_TEST_TMPDIR}/fake-repo"
  mkdir --parents "${fake_repo}/.githooks" "${fake_repo}/.ci"
  cp -- "${HOOK}" "${fake_repo}/.githooks/pre-commit"
  printf '#!/usr/bin/env bash\nexit 3\n' > "${fake_repo}/.ci/in-devshell"
  chmod +x "${fake_repo}/.ci/in-devshell"
  stage notes.txt 'nothing secret here'
  run_hook "${fake_repo}/.githooks/pre-commit"
  assert_failure 1
  assert_output --partial '--no-verify'
}

# commit_through_git <git commit args...> — commit in the fixture through real git
# with this hook active, so the hook sees the environment git gives it (a temporary
# GIT_INDEX_FILE for `-a`, a pathspec, or `--include`). The hooks directory holds
# only a symlink to this hook; the hook resolves its own repo through it.
commit_through_git() {
  local -r hooks_dir="${BATS_TEST_TMPDIR}/hooks"
  mkdir --parents "${hooks_dir}"
  ln --symbolic --force -- "${HOOK}" "${hooks_dir}/pre-commit"
  git_fixture::run "${FIXTURE}" -c core.hooksPath="${hooks_dir}" \
    -c user.name=test -c user.email=test@example.invalid commit --quiet "$@"
}

# seed_tracked_file — commit a clean tracked file, the starting point for `-a`.
seed_tracked_file() {
  stage tracked.txt 'nothing secret here'
  commit_through_git --message 'chore: seed'
}

@test "commit -a with a secret in a tracked file is rejected" {
  seed_tracked_file
  local -r before="$(git_fixture::run "${FIXTURE}" rev-parse HEAD)"
  printf 'token = %s\n' "$(fake_token)" > "${FIXTURE}/tracked.txt"
  run commit_through_git --all --message 'chore: change'
  assert_failure
  assert_output --partial 'leaks found: 1'
  run git_fixture::run "${FIXTURE}" rev-parse HEAD
  assert_output "${before}"
}

@test "commit with a pathspec and a secret in that path is rejected" {
  seed_tracked_file
  printf 'token = %s\n' "$(fake_token)" > "${FIXTURE}/tracked.txt"
  run commit_through_git --message 'chore: change' -- tracked.txt
  assert_failure
  assert_output --partial 'leaks found: 1'
}

@test "commit --include with a secret in the included path is rejected" {
  seed_tracked_file
  printf 'token = %s\n' "$(fake_token)" > "${FIXTURE}/tracked.txt"
  run commit_through_git --include --message 'chore: change' -- tracked.txt
  assert_failure
  assert_output --partial 'leaks found: 1'
}

@test "commit -a with only clean changes goes through" {
  seed_tracked_file
  printf 'still nothing secret\n' > "${FIXTURE}/tracked.txt"
  run commit_through_git --all --message 'chore: change'
  assert_success
}
