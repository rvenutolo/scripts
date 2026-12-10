# shellcheck disable=SC2030,SC2031 # BATS isolates each @test in its own subshell; CLAUDE_CONFIG_DIR mutations are intentional and correctly scoped per-test

bats_require_minimum_version 1.5.0

setup() {
  load '../test_helper/common'
  load '../test_helper/dual_mode'
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/args.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/strings.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/env.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/dirs.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/prompt.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/misc.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/files.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/claude.bash"
}

# Write a session jsonl fixture with cwd, gitBranch, and two distinct last-prompt lines.
make_full_session() {
  local -r path="${BATS_TEST_TMPDIR}/full.jsonl"
  {
    printf '%s\n' '{"type":"user","cwd":"/home/me/proj","gitBranch":"main"}'
    printf '%s\n' '{"type":"last-prompt","lastPrompt":"first thing"}'
    printf '%s\n' '{"type":"assistant","cwd":"/home/me/other"}'
    printf '%s\n' '{"type":"last-prompt","lastPrompt":"second thing"}'
    printf '%s\n' '{"type":"last-prompt","lastPrompt":"third thing"}'
  } > "${path}"
  printf '%s\n' "${path}"
}

# Write a session jsonl fixture with no last-prompt lines and no cwd/gitBranch.
make_empty_session() {
  local -r path="${BATS_TEST_TMPDIR}/empty.jsonl"
  {
    printf '%s\n' '{"type":"user"}'
    printf '%s\n' '{"type":"assistant"}'
  } > "${path}"
  printf '%s\n' "${path}"
}

# Write a session jsonl fixture whose cwd/gitBranch/lastPrompt values are JSON null.
# A trailing last-prompt line with a null lastPrompt mirrors real session-end markers.
make_null_session() {
  local -r path="${BATS_TEST_TMPDIR}/null.jsonl"
  {
    printf '%s\n' '{"type":"user","cwd":null,"gitBranch":null}'
    printf '%s\n' '{"type":"last-prompt","lastPrompt":"real prompt"}'
    printf '%s\n' '{"type":"last-prompt","lastPrompt":null}'
  } > "${path}"
  printf '%s\n' "${path}"
}

# Write a session jsonl fixture whose lastPrompt contains an embedded newline.
make_multiline_session() {
  local -r path="${BATS_TEST_TMPDIR}/multiline.jsonl"
  {
    printf '%s\n' '{"type":"last-prompt","lastPrompt":"line one\nline two"}'
  } > "${path}"
  printf '%s\n' "${path}"
}

# ---------- claude::encode_path ----------

@test "encode_path: config-style path replaces / and ." {
  run claude::encode_path '/home/x/.config/y'
  assert_success
  assert_output '-home-x--config-y'
}

@test "encode_path: lone slash -> dash" {
  run claude::encode_path '/'
  assert_success
  assert_equal "${output}" '-'
}

@test "encode_path: dotted path replaces every dot" {
  run claude::encode_path '/a/b.c.d/e'
  assert_success
  assert_output '-a-b-c-d-e'
}

@test "encode_path: trailing slash" {
  run claude::encode_path '/home/x/'
  assert_success
  assert_output '-home-x-'
}

@test "encode_path: relative path (no leading slash)" {
  run claude::encode_path 'a/b.c'
  assert_success
  assert_output 'a-b-c'
}

@test "encode_path: empty string -> empty" {
  run claude::encode_path ''
  assert_success
  assert_output ''
}

@test "encode_path: dies with 0 args" {
  run claude::encode_path
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "encode_path: dies with 2 args" {
  run claude::encode_path a b
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- claude::session_cwd ----------

@test "session_cwd: prints first cwd value" {
  local f
  f="$(make_full_session)"
  run claude::session_cwd "${f}"
  assert_success
  assert_output '/home/me/proj'
}

@test "session_cwd: empty when no cwd field" {
  local f
  f="$(make_empty_session)"
  run claude::session_cwd "${f}"
  assert_success
  assert_output ''
}

@test "session_cwd: empty when cwd value is JSON null" {
  local f
  f="$(make_null_session)"
  run claude::session_cwd "${f}"
  assert_success
  assert_output ''
}

@test "session_cwd: dies on missing file" {
  run claude::session_cwd "${BATS_TEST_TMPDIR}/nope.jsonl"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "session_cwd: dies with 0 args" {
  run claude::session_cwd
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "session_cwd: dies with 2 args" {
  run claude::session_cwd a b
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- claude::session_branch ----------

@test "session_branch: prints first gitBranch value" {
  local f
  f="$(make_full_session)"
  run claude::session_branch "${f}"
  assert_success
  assert_output 'main'
}

@test "session_branch: empty when no gitBranch field" {
  local f
  f="$(make_empty_session)"
  run claude::session_branch "${f}"
  assert_success
  assert_output ''
}

@test "session_branch: empty when gitBranch value is JSON null" {
  local f
  f="$(make_null_session)"
  run claude::session_branch "${f}"
  assert_success
  assert_output ''
}

@test "session_branch: dies on missing file" {
  run claude::session_branch "${BATS_TEST_TMPDIR}/nope.jsonl"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "session_branch: dies with 0 args" {
  run claude::session_branch
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "session_branch: dies with 2 args" {
  run claude::session_branch a b
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- claude::session_first_prompt ----------

@test "session_first_prompt: prints first last-prompt value" {
  local f
  f="$(make_full_session)"
  run claude::session_first_prompt "${f}"
  assert_success
  assert_output 'first thing'
}

@test "session_first_prompt: empty when no last-prompt lines" {
  local f
  f="$(make_empty_session)"
  run claude::session_first_prompt "${f}"
  assert_success
  assert_output ''
}

@test "session_first_prompt: dies on missing file" {
  run claude::session_first_prompt "${BATS_TEST_TMPDIR}/nope.jsonl"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "session_first_prompt: dies with 0 args" {
  run claude::session_first_prompt
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "session_first_prompt: dies with 2 args" {
  run claude::session_first_prompt a b
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- claude::session_last_prompt ----------

@test "session_last_prompt: prints last last-prompt value" {
  local f
  f="$(make_full_session)"
  run claude::session_last_prompt "${f}"
  assert_success
  assert_output 'third thing'
}

@test "session_last_prompt: differs from first prompt" {
  local f
  f="$(make_full_session)"
  local first last
  first="$(claude::session_first_prompt "${f}")"
  last="$(claude::session_last_prompt "${f}")"
  assert_equal "${first}" 'first thing'
  assert_equal "${last}" 'third thing'
  [[ "${first}" != "${last}" ]]
}

@test "session_last_prompt: skips trailing null lastPrompt, returns last real value" {
  local f
  f="$(make_null_session)"
  run claude::session_last_prompt "${f}"
  assert_success
  assert_output 'real prompt'
}

@test "session_last_prompt: empty when no last-prompt lines" {
  local f
  f="$(make_empty_session)"
  run claude::session_last_prompt "${f}"
  assert_success
  assert_output ''
}

@test "session_last_prompt: dies on missing file" {
  run claude::session_last_prompt "${BATS_TEST_TMPDIR}/nope.jsonl"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "session_last_prompt: dies with 0 args" {
  run claude::session_last_prompt
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "session_last_prompt: dies with 2 args" {
  run claude::session_last_prompt a b
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- claude::session_first_prompt (multi-line) ----------

@test "session_first_prompt: collapses embedded newline to a single line" {
  local f
  f="$(make_multiline_session)"
  run claude::session_first_prompt "${f}"
  assert_success
  assert_output 'line one line two'
}

# ---------- claude::session_recent_prompts ----------

@test "session_recent_prompts: returns last n prompts in chronological order" {
  local f
  f="$(make_full_session)"
  run claude::session_recent_prompts "${f}" 2
  assert_success
  assert_line --index 0 'second thing'
  assert_line --index 1 'third thing'
}

@test "session_recent_prompts: n larger than available returns all" {
  local f
  f="$(make_full_session)"
  run claude::session_recent_prompts "${f}" 10
  assert_success
  assert_line --index 0 'first thing'
  assert_line --index 2 'third thing'
}

@test "session_recent_prompts: n of 1 returns only the most recent" {
  local f
  f="$(make_full_session)"
  run claude::session_recent_prompts "${f}" 1
  assert_success
  assert_output 'third thing'
}

@test "session_recent_prompts: skips null lastPrompt values" {
  local f
  f="$(make_null_session)"
  run claude::session_recent_prompts "${f}" 3
  assert_success
  assert_output 'real prompt'
}

@test "session_recent_prompts: empty when no last-prompt lines" {
  local f
  f="$(make_empty_session)"
  run claude::session_recent_prompts "${f}" 3
  assert_success
  assert_output ''
}

@test "session_recent_prompts: collapses embedded newline to a single line" {
  local f
  f="$(make_multiline_session)"
  run claude::session_recent_prompts "${f}" 1
  assert_success
  assert_output 'line one line two'
}

@test "session_recent_prompts: dies when n is zero" {
  local f
  f="$(make_full_session)"
  run claude::session_recent_prompts "${f}" 0
  assert_failure
  assert_output --partial 'positive integer'
}

@test "session_recent_prompts: dies when n is non-numeric" {
  local f
  f="$(make_full_session)"
  run claude::session_recent_prompts "${f}" abc
  assert_failure
  assert_output --partial 'positive integer'
}

@test "session_recent_prompts: dies on missing file" {
  run claude::session_recent_prompts "${BATS_TEST_TMPDIR}/nope.jsonl" 3
  assert_failure
  assert_output --partial 'does not exist'
}

@test "session_recent_prompts: dies with 1 arg" {
  run claude::session_recent_prompts "${BATS_TEST_TMPDIR}/x.jsonl"
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "session_recent_prompts: dies with 3 args" {
  run claude::session_recent_prompts a b c
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

# ---------- claude::session_preview ----------

@test "session_preview: shows first message and last n messages" {
  local f
  f="$(make_full_session)"
  run claude::session_preview "${f}" 2
  assert_success
  assert_output --partial 'First message:'
  assert_output --partial 'first thing'
  assert_output --partial 'Last 2 messages:'
  assert_output --partial '- second thing'
  assert_output --partial '- third thing'
}

@test "session_preview: placeholder when no first message" {
  local f
  f="$(make_empty_session)"
  run claude::session_preview "${f}" 3
  assert_success
  assert_output --partial '(no prompt)'
}

@test "session_preview: dies when n is non-numeric" {
  local f
  f="$(make_full_session)"
  run claude::session_preview "${f}" xyz
  assert_failure
  assert_output --partial 'count must be a positive integer: xyz'
}

@test "session_preview: dies on missing file" {
  run claude::session_preview "${BATS_TEST_TMPDIR}/nope.jsonl" 3
  assert_failure
  assert_output --partial 'does not exist'
}

@test "session_preview: dies with 1 arg" {
  run claude::session_preview "${BATS_TEST_TMPDIR}/x.jsonl"
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "session_preview: dies with 3 args" {
  run claude::session_preview a b c
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

# ---------- claude::config_dir ----------

@test "config_dir: honors a set CLAUDE_CONFIG_DIR even under the work tree" {
  export WORK_PROJECTS_DIR="${BATS_TEST_TMPDIR}/Work"
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${WORK_PROJECTS_DIR}/repo"
  cd "${WORK_PROJECTS_DIR}/repo"
  export CLAUDE_CONFIG_DIR='/custom/dir'
  run claude::config_dir
  assert_success
  assert_output '/custom/dir'
}

@test "config_dir: empty CLAUDE_CONFIG_DIR derives instead" {
  export WORK_PROJECTS_DIR="${BATS_TEST_TMPDIR}/Work"
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${WORK_PROJECTS_DIR}/repo"
  cd "${WORK_PROJECTS_DIR}/repo"
  CLAUDE_CONFIG_DIR='' run claude::config_dir
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/work"
}

@test "config_dir: work projects dir itself derives work" {
  unset CLAUDE_CONFIG_DIR
  export WORK_PROJECTS_DIR="${BATS_TEST_TMPDIR}/Work"
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${WORK_PROJECTS_DIR}"
  cd "${WORK_PROJECTS_DIR}"
  run claude::config_dir
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/work"
}

@test "config_dir: nested dir under work projects derives work" {
  unset CLAUDE_CONFIG_DIR
  export WORK_PROJECTS_DIR="${BATS_TEST_TMPDIR}/Work"
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${WORK_PROJECTS_DIR}/repo/src/main"
  cd "${WORK_PROJECTS_DIR}/repo/src/main"
  run claude::config_dir
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/work"
}

@test "config_dir: dir outside work projects derives personal" {
  unset CLAUDE_CONFIG_DIR
  export WORK_PROJECTS_DIR="${BATS_TEST_TMPDIR}/Work"
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${BATS_TEST_TMPDIR}/elsewhere"
  cd "${BATS_TEST_TMPDIR}/elsewhere"
  run claude::config_dir
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/personal"
}

@test "config_dir: sibling dir sharing the work prefix derives personal" {
  unset CLAUDE_CONFIG_DIR
  export WORK_PROJECTS_DIR="${BATS_TEST_TMPDIR}/Work"
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${BATS_TEST_TMPDIR}/Workspace"
  cd "${BATS_TEST_TMPDIR}/Workspace"
  run claude::config_dir
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/personal"
}

@test "config_dir: dies with 1 arg" {
  run claude::config_dir extra
  assert_failure
  assert_output --partial 'Expected no arguments'
}

# ---------- claude::projects_dir ----------

@test "projects_dir: prints CLAUDE_CONFIG_DIR/projects" {
  export CLAUDE_CONFIG_DIR=/tmp/whatever
  run claude::projects_dir
  assert_success
  assert_output '/tmp/whatever/projects'
}

@test "projects_dir: derives when CLAUDE_CONFIG_DIR empty" {
  export WORK_PROJECTS_DIR="${BATS_TEST_TMPDIR}/Work"
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${BATS_TEST_TMPDIR}/elsewhere"
  cd "${BATS_TEST_TMPDIR}/elsewhere"
  CLAUDE_CONFIG_DIR='' run claude::projects_dir
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/personal/projects"
}

@test "projects_dir: dies with 1 arg" {
  export CLAUDE_CONFIG_DIR=/tmp/whatever
  run claude::projects_dir extra
  assert_failure
  assert_output --partial 'Expected no arguments'
}

# ---------- claude::profile_dirs ----------

@test "profile_dirs: prints both profile dirs, personal first" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${XDG_CONFIG_HOME}/claude/personal" "${XDG_CONFIG_HOME}/claude/work"
  run claude::profile_dirs
  assert_success
  assert_line --index 0 "${XDG_CONFIG_HOME}/claude/personal"
  assert_line --index 1 "${XDG_CONFIG_HOME}/claude/work"
  assert_equal "${#lines[@]}" 2
}

@test "profile_dirs: prints only personal when work is absent" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${XDG_CONFIG_HOME}/claude/personal"
  run claude::profile_dirs
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/personal"
}

@test "profile_dirs: prints only work when personal is absent" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${XDG_CONFIG_HOME}/claude/work"
  run claude::profile_dirs
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/work"
}

@test "profile_dirs: prints nothing and succeeds when neither profile exists" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${XDG_CONFIG_HOME}/claude"
  run claude::profile_dirs
  assert_success
  refute_output
}

@test "profile_dirs: prints nothing when the claude config parent itself is absent" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/nonexistent"
  run claude::profile_dirs
  assert_success
  refute_output
}

@test "profile_dirs: skips a profile path that is a regular file" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${XDG_CONFIG_HOME}/claude/work"
  touch "${XDG_CONFIG_HOME}/claude/personal"
  run claude::profile_dirs
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/work"
}

@test "profile_dirs: follows a symlink pointing at a real dir" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${XDG_CONFIG_HOME}/claude" "${BATS_TEST_TMPDIR}/elsewhere"
  ln --symbolic "${BATS_TEST_TMPDIR}/elsewhere" "${XDG_CONFIG_HOME}/claude/personal"
  run claude::profile_dirs
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/personal"
}

@test "profile_dirs: skips a symlink pointing at a nonexistent target" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir --parents "${XDG_CONFIG_HOME}/claude/work"
  ln --symbolic "${BATS_TEST_TMPDIR}/gone" "${XDG_CONFIG_HOME}/claude/personal"
  run claude::profile_dirs
  assert_success
  assert_output "${XDG_CONFIG_HOME}/claude/work"
}

@test "profile_dirs: ignores a set CLAUDE_CONFIG_DIR" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  export CLAUDE_CONFIG_DIR='/custom/dir'
  mkdir --parents "${XDG_CONFIG_HOME}/claude/personal" "${XDG_CONFIG_HOME}/claude/work"
  run claude::profile_dirs
  assert_success
  assert_line --index 0 "${XDG_CONFIG_HOME}/claude/personal"
  assert_line --index 1 "${XDG_CONFIG_HOME}/claude/work"
  refute_line '/custom/dir'
}

@test "profile_dirs: ignores PWD under the work projects tree" {
  unset CLAUDE_CONFIG_DIR
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  export WORK_PROJECTS_DIR="${BATS_TEST_TMPDIR}/Work"
  mkdir --parents "${XDG_CONFIG_HOME}/claude/personal" "${XDG_CONFIG_HOME}/claude/work" "${WORK_PROJECTS_DIR}/repo"
  cd "${WORK_PROJECTS_DIR}/repo"
  run claude::profile_dirs
  assert_success
  assert_equal "${#lines[@]}" 2
}

@test "profile_dirs: dies with 1 arg" {
  export XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  run claude::profile_dirs extra
  assert_failure 1
  assert_output --partial 'Expected no arguments'
}

# ---------- claude::drop_builtin_plugin_ids ----------

@test "drop_builtin_plugin_ids: mixed input keeps non-builtin IDs in order (stdin)" {
  dual_mode::assert_stdin 'claude::drop_builtin_plugin_ids' $'a@mkt\nb@builtin\nc@other\n' $'a@mkt\nc@other'
}

@test "drop_builtin_plugin_ids: mixed input keeps non-builtin IDs in order (file)" {
  dual_mode::assert_file 'claude::drop_builtin_plugin_ids' $'a@mkt\nb@builtin\nc@other\n' $'a@mkt\nc@other'
}

@test "drop_builtin_plugin_ids: all builtin prints nothing and succeeds (stdin)" {
  dual_mode::assert_stdin 'claude::drop_builtin_plugin_ids' $'a@builtin\nb@builtin\n' ''
}

@test "drop_builtin_plugin_ids: all builtin prints nothing and succeeds (file)" {
  dual_mode::assert_file 'claude::drop_builtin_plugin_ids' $'a@builtin\nb@builtin\n' ''
}

@test "drop_builtin_plugin_ids: no builtin passes everything (stdin)" {
  dual_mode::assert_stdin 'claude::drop_builtin_plugin_ids' $'a@m\nb@n\n' $'a@m\nb@n'
}

@test "drop_builtin_plugin_ids: no builtin passes everything (file)" {
  dual_mode::assert_file 'claude::drop_builtin_plugin_ids' $'a@m\nb@n\n' $'a@m\nb@n'
}

@test "drop_builtin_plugin_ids: empty input prints nothing (stdin)" {
  dual_mode::assert_stdin 'claude::drop_builtin_plugin_ids' '' ''
}

@test "drop_builtin_plugin_ids: empty input prints nothing (file)" {
  dual_mode::assert_file 'claude::drop_builtin_plugin_ids' '' ''
}

@test "drop_builtin_plugin_ids: builtin only as a substring is kept (stdin)" {
  dual_mode::assert_stdin 'claude::drop_builtin_plugin_ids' \
    $'foo-builtin@mkt\nx@builtin-mkt\nx@builtinx\n' $'foo-builtin@mkt\nx@builtin-mkt\nx@builtinx'
}

@test "drop_builtin_plugin_ids: builtin only as a substring is kept (file)" {
  dual_mode::assert_file 'claude::drop_builtin_plugin_ids' \
    $'foo-builtin@mkt\nx@builtin-mkt\nx@builtinx\n' $'foo-builtin@mkt\nx@builtin-mkt\nx@builtinx'
}

@test "drop_builtin_plugin_ids: last line without a trailing newline is kept (stdin)" {
  dual_mode::assert_stdin 'claude::drop_builtin_plugin_ids' $'a@m\nb@n' $'a@m\nb@n'
}

@test "drop_builtin_plugin_ids: last line without a trailing newline is kept (file)" {
  dual_mode::assert_file 'claude::drop_builtin_plugin_ids' $'a@m\nb@n' $'a@m\nb@n'
}

@test "drop_builtin_plugin_ids: two args fails the arity guard" {
  run claude::drop_builtin_plugin_ids a b
  assert_failure 1
  assert_output --partial 'Expected exactly 1 argument'
}
