setup() {
  load '../test_helper/common'
  load '../test_helper/path_shim'
  load '../test_helper/cli_shim'
  CHECK="${REPO_DIR}/.ci/report-scheduled-failure"
  export GH_REPO='someone/somewhere'
  WORKFLOW='Secret scan'
  RUN_URL='https://github.com/someone/somewhere/actions/runs/123'
}

# BASH_ENV is neutralized on every invocation: the script's own `#!/usr/bin/env bash`
# startup would re-source ~/.bashrc, which re-prepends the real nix PATH and would
# shadow the gh shim with the REAL gh. This script files issues on a live repo, so an
# unshimmed invocation is not a failed test — it is an unintended write.
run_check() {
  BASH_ENV="${SAFE_BASH_ENV}" run "$@"
}

report() {
  run_check "${CHECK}" "${WORKFLOW}" "${RUN_URL}"
}

@test "--help exits 0 and prints help text" {
  run_check "${CHECK}" --help
  assert_success
  assert_output --partial 'workflow_name'
}

@test "dies when given one argument" {
  cli_shim::record 'gh'
  run_check "${CHECK}" "${WORKFLOW}"
  assert_failure 1
  assert_output --partial 'Expected exactly 2 arguments'
  run cli_shim::call_count 'gh'
  assert_output '0'
}

@test "dies when given three arguments" {
  cli_shim::record 'gh'
  run_check "${CHECK}" "${WORKFLOW}" "${RUN_URL}" 'extra'
  assert_failure 1
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "dies when GH_REPO is unset" {
  cli_shim::record 'gh'
  unset GH_REPO
  report
  assert_failure
  assert_output --partial 'GH_REPO'
  run cli_shim::call_count 'gh'
  assert_output '0'
}

@test "opens an issue when none is open" {
  cli_shim::record_stateful 'gh' '[]' ''
  report
  assert_success
  run cli_shim::calls 'gh'
  assert_output --partial 'issue list --repo someone/somewhere --state open --label scheduled-failure'
  assert_output --partial 'issue create --repo someone/somewhere --title Scheduled run failed: Secret scan --label scheduled-failure'
  assert_output --partial "${RUN_URL}"
  assert_output --partial "<!-- scheduled-failure run=${RUN_URL} -->"
  refute_output --partial 'issue comment'
}

@test "comments on the open issue for the workflow" {
  cli_shim::record_stateful 'gh' \
    '[{"number":3,"title":"Scheduled run failed: Links"},{"number":7,"title":"Scheduled run failed: Secret scan"}]' \
    '{"body":"<!-- scheduled-failure run=https://x/1 -->","comments":[]}' \
    ''
  report
  assert_success
  run cli_shim::calls 'gh'
  assert_output --partial 'issue view 7 --repo someone/somewhere --json body,comments'
  assert_output --partial 'issue comment 7 --repo someone/somewhere --body'
  assert_output --partial "<!-- scheduled-failure run=${RUN_URL} -->"
  refute_output --partial 'issue create'
}

@test "matches the workflow's issue by exact title" {
  cli_shim::record_stateful 'gh' '[{"number":9,"title":"Scheduled run failed: Secret scan old"}]' ''
  report
  assert_success
  run cli_shim::calls 'gh'
  assert_output --partial 'issue create'
  refute_output --partial 'issue comment'
}

@test "a repeat for an already-reported run is a no-op" {
  cli_shim::record_stateful 'gh' \
    '[{"number":7,"title":"Scheduled run failed: Secret scan"}]' \
    "{\"body\":\"first\",\"comments\":[{\"body\":\"text\\n<!-- scheduled-failure run=${RUN_URL} -->\"}]}"
  report
  assert_success
  run cli_shim::call_count 'gh'
  assert_output '2'
}

@test "a repeat whose marker is in the issue body is a no-op" {
  cli_shim::record_stateful 'gh' \
    '[{"number":7,"title":"Scheduled run failed: Secret scan"}]' \
    "{\"body\":\"text\\n<!-- scheduled-failure run=${RUN_URL} -->\",\"comments\":[]}"
  report
  assert_success
  run cli_shim::call_count 'gh'
  assert_output '2'
}

@test "comments on an open issue whose body and comment bodies are null" {
  cli_shim::record_stateful 'gh' \
    '[{"number":7,"title":"Scheduled run failed: Secret scan"}]' \
    '{"body":null,"comments":[{"body":null}]}' \
    ''
  report
  assert_success
  run cli_shim::calls 'gh'
  assert_output --partial 'issue comment 7 --repo someone/somewhere --body'
}

@test "fails when gh fails" {
  path_shim::add 'gh' '#!/usr/bin/env bash
exit 1'
  report
  assert_failure 1
}

@test "fails when gh returns unparsable JSON" {
  cli_shim::record_stateful 'gh' 'not json' ''
  report
  assert_failure 5
  run cli_shim::calls 'gh'
  refute_output --partial 'issue create'
}
