bats_require_minimum_version 1.5.0

setup() {
  load '../test_helper/common'
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/args.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/strings.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/misc.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/dirs.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/prompt.bash"
  # shellcheck disable=SC1091
  source "${SCRIPTS_DIR}/functions/files.bash"
  # shellcheck disable=SC1091
  source "${REPO_DIR}/test/test_helper/dual_mode.bash"
}

# ---------- files::exists ----------

@test "exists: regular file -> true" {
  : > "${BATS_TEST_TMPDIR}/f"
  run files::exists "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "exists: dir -> false" {
  mkdir --parents "${BATS_TEST_TMPDIR}/d"
  run files::exists "${BATS_TEST_TMPDIR}/d"
  assert_failure
}

@test "exists: missing -> false" {
  run files::exists "${BATS_TEST_TMPDIR}/nope"
  assert_failure
}

@test "exists: symlink to file -> true" {
  : > "${BATS_TEST_TMPDIR}/target"
  ln --symbolic "${BATS_TEST_TMPDIR}/target" "${BATS_TEST_TMPDIR}/link"
  run files::exists "${BATS_TEST_TMPDIR}/link"
  assert_success
}

@test "exists: broken symlink -> false" {
  ln --symbolic "${BATS_TEST_TMPDIR}/missing" "${BATS_TEST_TMPDIR}/broken"
  run files::exists "${BATS_TEST_TMPDIR}/broken"
  assert_failure
}

@test "exists: dies with 0 args" {
  run files::exists
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::assert_exists ----------

@test "assert_exists: file present -> success" {
  : > "${BATS_TEST_TMPDIR}/f"
  run files::assert_exists "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "assert_exists: missing -> dies" {
  run files::assert_exists "${BATS_TEST_TMPDIR}/nope"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "assert_exists: dies with 0 args" {
  run files::assert_exists < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::any_exists ----------

@test "any_exists: file -> true" {
  : > "${BATS_TEST_TMPDIR}/f"
  run files::any_exists "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "any_exists: dir -> true" {
  mkdir --parents "${BATS_TEST_TMPDIR}/d"
  run files::any_exists "${BATS_TEST_TMPDIR}/d"
  assert_success
}

@test "any_exists: symlink (live) -> true" {
  : > "${BATS_TEST_TMPDIR}/t"
  ln --symbolic "${BATS_TEST_TMPDIR}/t" "${BATS_TEST_TMPDIR}/l"
  run files::any_exists "${BATS_TEST_TMPDIR}/l"
  assert_success
}

@test "any_exists: missing -> false" {
  run files::any_exists "${BATS_TEST_TMPDIR}/nope"
  assert_failure
}

@test "any_exists: dies with 0 args" {
  run files::any_exists < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::is_readable ----------

@test "is_readable: readable file -> true" {
  : > "${BATS_TEST_TMPDIR}/f"
  run files::is_readable "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "is_readable: unreadable file -> false" {
  : > "${BATS_TEST_TMPDIR}/f"
  chmod 000 "${BATS_TEST_TMPDIR}/f"
  if [[ "$(id -u)" -eq 0 ]]; then
    skip 'root bypasses read perms'
  fi
  run files::is_readable "${BATS_TEST_TMPDIR}/f"
  assert_failure
  chmod 644 "${BATS_TEST_TMPDIR}/f"
}

@test "is_readable: missing -> false" {
  run files::is_readable "${BATS_TEST_TMPDIR}/nope"
  assert_failure
}

@test "is_readable: dies with 0 args" {
  run files::is_readable < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::is_executable ----------

@test "is_executable: regular executable file -> true" {
  : > "${BATS_TEST_TMPDIR}/f"
  chmod +x "${BATS_TEST_TMPDIR}/f"
  run files::is_executable "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "is_executable: regular non-executable file -> false" {
  : > "${BATS_TEST_TMPDIR}/f"
  chmod 644 "${BATS_TEST_TMPDIR}/f"
  run files::is_executable "${BATS_TEST_TMPDIR}/f"
  assert_failure
}

@test "is_executable: dir (executable) -> false" {
  mkdir --parents "${BATS_TEST_TMPDIR}/d"
  run files::is_executable "${BATS_TEST_TMPDIR}/d"
  assert_failure
}

@test "is_executable: symlink to executable file -> true" {
  : > "${BATS_TEST_TMPDIR}/target"
  chmod +x "${BATS_TEST_TMPDIR}/target"
  ln --symbolic "${BATS_TEST_TMPDIR}/target" "${BATS_TEST_TMPDIR}/link"
  run files::is_executable "${BATS_TEST_TMPDIR}/link"
  assert_success
}

@test "is_executable: symlink to non-executable file -> false" {
  : > "${BATS_TEST_TMPDIR}/target"
  chmod 644 "${BATS_TEST_TMPDIR}/target"
  ln --symbolic "${BATS_TEST_TMPDIR}/target" "${BATS_TEST_TMPDIR}/link"
  run files::is_executable "${BATS_TEST_TMPDIR}/link"
  assert_failure
}

@test "is_executable: symlink to dir -> false" {
  mkdir --parents "${BATS_TEST_TMPDIR}/d"
  ln --symbolic "${BATS_TEST_TMPDIR}/d" "${BATS_TEST_TMPDIR}/link"
  run files::is_executable "${BATS_TEST_TMPDIR}/link"
  assert_failure
}

@test "is_executable: broken symlink -> false" {
  ln --symbolic "${BATS_TEST_TMPDIR}/missing" "${BATS_TEST_TMPDIR}/broken"
  run files::is_executable "${BATS_TEST_TMPDIR}/broken"
  assert_failure
}

@test "is_executable: missing path -> false" {
  run files::is_executable "${BATS_TEST_TMPDIR}/nope"
  assert_failure
}

@test "is_executable: dies with 0 args" {
  run files::is_executable
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "is_executable: dies with 2 args" {
  run files::is_executable 'a' 'b'
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::assert_executable ----------

@test "assert_executable: executable file -> success" {
  : > "${BATS_TEST_TMPDIR}/f"
  chmod +x "${BATS_TEST_TMPDIR}/f"
  run files::assert_executable "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "assert_executable: non-executable file -> dies" {
  : > "${BATS_TEST_TMPDIR}/f"
  chmod 644 "${BATS_TEST_TMPDIR}/f"
  run files::assert_executable "${BATS_TEST_TMPDIR}/f"
  assert_failure
  assert_output --partial 'is not executable'
}

@test "assert_executable: dir -> dies" {
  mkdir --parents "${BATS_TEST_TMPDIR}/d"
  run files::assert_executable "${BATS_TEST_TMPDIR}/d"
  assert_failure
  assert_output --partial 'is not executable'
}

@test "assert_executable: missing -> dies" {
  run files::assert_executable "${BATS_TEST_TMPDIR}/nope"
  assert_failure
  assert_output --partial 'is not executable'
}

@test "assert_executable: symlink to executable file -> success" {
  : > "${BATS_TEST_TMPDIR}/target"
  chmod +x "${BATS_TEST_TMPDIR}/target"
  ln --symbolic "${BATS_TEST_TMPDIR}/target" "${BATS_TEST_TMPDIR}/link"
  run files::assert_executable "${BATS_TEST_TMPDIR}/link"
  assert_success
}

@test "assert_executable: symlink to dir -> dies" {
  mkdir --parents "${BATS_TEST_TMPDIR}/d"
  ln --symbolic "${BATS_TEST_TMPDIR}/d" "${BATS_TEST_TMPDIR}/link"
  run files::assert_executable "${BATS_TEST_TMPDIR}/link"
  assert_failure
  assert_output --partial 'is not executable'
}

@test "assert_executable: dies with 0 args" {
  run files::assert_executable < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::is_empty ----------

@test "is_empty: empty file -> true" {
  : > "${BATS_TEST_TMPDIR}/f"
  run files::is_empty "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "is_empty: non-empty file -> false" {
  printf 'x' > "${BATS_TEST_TMPDIR}/f"
  run files::is_empty "${BATS_TEST_TMPDIR}/f"
  assert_failure
}

@test "is_empty: missing -> false" {
  run files::is_empty "${BATS_TEST_TMPDIR}/nope"
  assert_failure
}

@test "is_empty: dir -> false" {
  mkdir --parents "${BATS_TEST_TMPDIR}/d"
  run files::is_empty "${BATS_TEST_TMPDIR}/d"
  assert_failure
}

@test "is_empty: symlink to empty file -> true" {
  : > "${BATS_TEST_TMPDIR}/target"
  ln --symbolic "${BATS_TEST_TMPDIR}/target" "${BATS_TEST_TMPDIR}/link"
  run files::is_empty "${BATS_TEST_TMPDIR}/link"
  assert_success
}

@test "is_empty: dies with 0 args" {
  run files::is_empty
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "is_empty: dies with 2 args" {
  run files::is_empty 'a' 'b'
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::is_non_empty ----------

@test "is_non_empty: non-empty file -> true" {
  printf 'x' > "${BATS_TEST_TMPDIR}/f"
  run files::is_non_empty "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "is_non_empty: empty file -> false" {
  : > "${BATS_TEST_TMPDIR}/f"
  run files::is_non_empty "${BATS_TEST_TMPDIR}/f"
  assert_failure
}

@test "is_non_empty: missing -> false" {
  run files::is_non_empty "${BATS_TEST_TMPDIR}/nope"
  assert_failure
}

@test "is_non_empty: dir -> false" {
  mkdir --parents "${BATS_TEST_TMPDIR}/d"
  run files::is_non_empty "${BATS_TEST_TMPDIR}/d"
  assert_failure
}

@test "is_non_empty: symlink to non-empty file -> true" {
  printf 'x' > "${BATS_TEST_TMPDIR}/target"
  ln --symbolic "${BATS_TEST_TMPDIR}/target" "${BATS_TEST_TMPDIR}/link"
  run files::is_non_empty "${BATS_TEST_TMPDIR}/link"
  assert_success
}

@test "is_non_empty: dies with 0 args" {
  run files::is_non_empty
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "is_non_empty: dies with 2 args" {
  run files::is_non_empty 'a' 'b'
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::assert_empty ----------

@test "assert_empty: empty file -> success" {
  : > "${BATS_TEST_TMPDIR}/f"
  run files::assert_empty "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "assert_empty: non-empty file -> dies" {
  printf 'x' > "${BATS_TEST_TMPDIR}/f"
  run files::assert_empty "${BATS_TEST_TMPDIR}/f"
  assert_failure
  assert_output --partial 'does not exist or is not empty'
}

@test "assert_empty: missing -> dies" {
  run files::assert_empty "${BATS_TEST_TMPDIR}/nope"
  assert_failure
  assert_output --partial 'does not exist or is not empty'
}

@test "assert_empty: dies with 0 args" {
  run files::assert_empty < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::assert_non_empty ----------

@test "assert_non_empty: non-empty file -> success" {
  printf 'x' > "${BATS_TEST_TMPDIR}/f"
  run files::assert_non_empty "${BATS_TEST_TMPDIR}/f"
  assert_success
}

@test "assert_non_empty: empty file -> dies" {
  : > "${BATS_TEST_TMPDIR}/f"
  run files::assert_non_empty "${BATS_TEST_TMPDIR}/f"
  assert_failure
  assert_output --partial 'does not exist or is empty'
}

@test "assert_non_empty: missing -> dies" {
  run files::assert_non_empty "${BATS_TEST_TMPDIR}/nope"
  assert_failure
  assert_output --partial 'does not exist or is empty'
}

@test "assert_non_empty: dies with 0 args" {
  run files::assert_non_empty < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::size_gb ----------

@test "size_gb: tiny file -> 0 (bc with scale=2 omits trailing zeros for 0)" {
  : > "${BATS_TEST_TMPDIR}/f"
  run files::size_gb "${BATS_TEST_TMPDIR}/f"
  assert_success
  # bc outputs '0' for 0/N at scale=2; encode actual behavior, not idealized form.
  assert_output --regexp '^(0|[0-9]*\.[0-9]+)$'
}

@test "size_gb: missing dies" {
  run files::size_gb "${BATS_TEST_TMPDIR}/nope"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "size_gb: dies with 0 args" {
  run files::size_gb < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::mtime_epoch ----------

@test "mtime_epoch: returns file mtime as epoch seconds" {
  local -r file="${BATS_TEST_TMPDIR}/mt"
  : > "${file}"
  touch -d '2020-01-02 03:04:05' "${file}"
  run files::mtime_epoch "${file}"
  assert_success
  assert_output "$(date -d '2020-01-02 03:04:05' +%s)"
}

@test "mtime_epoch: missing file dies" {
  run files::mtime_epoch "${BATS_TEST_TMPDIR}/does-not-exist"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "mtime_epoch: 0 args dies" {
  run files::mtime_epoch
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "mtime_epoch: 2 args dies" {
  run files::mtime_epoch a b
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::hash ----------

@test "hash file: known content -> known sha256" {
  dual_mode::assert_file 'files::hash' 'hello' \
    '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824'
}

@test "hash stdin: known content -> known sha256" {
  dual_mode::assert_stdin 'files::hash' 'hello' \
    '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824'
}

@test "hash file: empty file -> sha256 of empty string" {
  dual_mode::assert_file 'files::hash' '' \
    'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'
}

@test "hash stdin: empty stdin -> sha256 of empty string" {
  run bash -c "source '${SCRIPTS_DIR}/.functions.bash'; : | files::hash"
  assert_success
  assert_output 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'
}

@test "hash file: multi-line content" {
  dual_mode::assert_file 'files::hash' $'line1\nline2\n' \
    "$(printf '%s' $'line1\nline2\n' | sha256sum | cut --delimiter=' ' --fields=1)"
}

@test "hash stdin: multi-line content" {
  dual_mode::assert_stdin 'files::hash' $'line1\nline2\n' \
    "$(printf '%s' $'line1\nline2\n' | sha256sum | cut --delimiter=' ' --fields=1)"
}

@test "hash file: missing file -> dies" {
  run files::hash "${BATS_TEST_TMPDIR}/nope"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "hash: dies with 2 args" {
  run bash -c "source '${SCRIPTS_DIR}/.functions.bash'; files::hash a b"
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::hash_if_exists ----------

@test "hash_if_exists: known content -> known sha256" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s' 'hello' > "${file}"
  run files::hash_if_exists "${file}"
  assert_success
  assert_output '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824'
}

@test "hash_if_exists: empty file -> sha256 of empty string" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  : > "${file}"
  run files::hash_if_exists "${file}"
  assert_success
  assert_output 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'
}

@test "hash_if_exists: multi-line content" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s' $'line1\nline2\n' > "${file}"
  run files::hash_if_exists "${file}"
  assert_success
  assert_output "$(printf '%s' $'line1\nline2\n' | sha256sum | cut --delimiter=' ' --fields=1)"
}

@test "hash_if_exists: missing file -> empty output, success" {
  run files::hash_if_exists "${BATS_TEST_TMPDIR}/nope"
  assert_success
  assert_output ''
}

@test "hash_if_exists: dies with 0 args" {
  run bash -c "source '${SCRIPTS_DIR}/.functions.bash'; files::hash_if_exists"
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "hash_if_exists: dies with 2 args" {
  run bash -c "source '${SCRIPTS_DIR}/.functions.bash'; files::hash_if_exists a b"
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::data_lines ----------

@test "data_lines: prints data lines in order" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' 'one' 'two' 'three' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output $'one\ntwo\nthree'
}

@test "data_lines: single data line" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' 'only' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output 'only'
}

@test "data_lines: skips empty lines" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' '' 'one' '' '' 'two' '' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output $'one\ntwo'
}

@test "data_lines: skips whitespace-only lines" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' '   ' 'one' $'\t' $' \t ' 'two' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output $'one\ntwo'
}

@test "data_lines: skips lines starting with #" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' '# header' 'one' '#' '#two' 'three' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output $'one\nthree'
}

@test "data_lines: indented # is data" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' '  # indented' $'\t# tabbed' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output $'  # indented\n\t# tabbed'
}

@test "data_lines: # after data is kept as part of the line" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' 'path # note' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output 'path # note'
}

@test "data_lines: surrounding whitespace and inner tabs are kept" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' '  lead' 'trail  ' $'a\tb\tc' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output $'  lead\ntrail  \na\tb\tc'
}

@test "data_lines: backslashes are kept" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' 'a\nb\\c' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output 'a\nb\\c'
}

@test "data_lines: last line without a trailing newline is kept" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s' $'one\ntwo' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output $'one\ntwo'
}

@test "data_lines: only line without a trailing newline is kept" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s' 'only' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output 'only'
}

@test "data_lines: comment as unterminated last line is skipped" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s' $'one\n# trailing' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output 'one'
}

@test "data_lines: empty file -> no output, success" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  : > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output ''
}

@test "data_lines: only comments and blanks -> no output, success" {
  local -r file="${BATS_TEST_TMPDIR}/f"
  printf '%s\n' '# a' '' '   ' '# b' > "${file}"
  run files::data_lines "${file}"
  assert_success
  assert_output ''
}

@test "data_lines: missing file -> dies" {
  run files::data_lines "${BATS_TEST_TMPDIR}/nope"
  assert_failure 1
  assert_output --partial "${BATS_TEST_TMPDIR}/nope does not exist"
}

@test "data_lines: directory -> dies" {
  mkdir --parents "${BATS_TEST_TMPDIR}/d"
  run files::data_lines "${BATS_TEST_TMPDIR}/d"
  assert_failure 1
  assert_output --partial 'does not exist'
}

@test "data_lines: dies with 0 args" {
  run files::data_lines < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "data_lines: dies with 2 args" {
  run files::data_lines a b
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- files::write (canonical) ----------

@test "write: nonexistent dest -> creates with content (auto-answer Y)" {
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  files::write "${BATS_TEST_TMPDIR}/f" 'hello'
  [[ -f "${BATS_TEST_TMPDIR}/f" ]]
  [[ "$(< "${BATS_TEST_TMPDIR}/f")" == 'hello' ]]
}

@test "write: identical content short-circuits silently (no prompt needed)" {
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/f"
  run files::write "${BATS_TEST_TMPDIR}/f" 'same'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/f")" == 'same' ]]
}

@test "write: different content with auto-answer Y -> overwrites" {
  printf '%s\n' 'old' > "${BATS_TEST_TMPDIR}/f"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  files::write "${BATS_TEST_TMPDIR}/f" 'new'
  [[ "$(< "${BATS_TEST_TMPDIR}/f")" == 'new' ]]
}

@test "write: different content with prompt rejected -> preserves old" {
  printf '%s\n' 'old' > "${BATS_TEST_TMPDIR}/f"
  run files::write "${BATS_TEST_TMPDIR}/f" 'new' <<< 'n'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/f")" == 'old' ]]
}

@test "write: missing parent dir auto-created" {
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  files::write "${BATS_TEST_TMPDIR}/a/b/c/f" 'content'
  [[ -f "${BATS_TEST_TMPDIR}/a/b/c/f" ]]
}

@test "write: emits Writing/Wrote on stderr" {
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run --separate-stderr files::write "${BATS_TEST_TMPDIR}/f" 'content'
  assert_success
  assert_stderr --partial 'Writing'
  assert_stderr --partial 'Wrote'
}

@test "write: dies with 1 arg" {
  run files::write 'a'
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "write: dies with 3 args" {
  run files::write 'a' 'b' 'c'
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

# ---------- files::write_quiet ----------

@test "write_quiet: works like write but no log lines" {
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run --separate-stderr files::write_quiet "${BATS_TEST_TMPDIR}/f" 'content'
  assert_success
  refute_stderr --partial 'Writing'
  refute_stderr --partial 'Wrote'
  [[ "$(< "${BATS_TEST_TMPDIR}/f")" == 'content' ]]
}

@test "write_quiet: identical content short-circuits" {
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/f"
  run files::write_quiet "${BATS_TEST_TMPDIR}/f" 'same'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/f")" == 'same' ]]
}

@test "write_quiet: different content with prompt rejected -> preserves old" {
  printf '%s\n' 'old' > "${BATS_TEST_TMPDIR}/f"
  run files::write_quiet "${BATS_TEST_TMPDIR}/f" 'new' <<< 'n'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/f")" == 'old' ]]
}

@test "write_quiet: dies with 1 arg" {
  run files::write_quiet 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

# ---------- files::move ----------

@test "move: src -> nonexistent dest with auto-answer Y" {
  printf '%s\n' 'data' > "${BATS_TEST_TMPDIR}/src"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  files::move "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  [[ ! -e "${BATS_TEST_TMPDIR}/src" ]]
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'data' ]]
}

@test "move: byte-identical dest -> src removed, no prompt" {
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/dest"
  run files::move "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  assert_success
  [[ ! -e "${BATS_TEST_TMPDIR}/src" ]]
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'same' ]]
}

@test "move: different dest auto-answer Y -> overwrites" {
  printf '%s\n' 'new' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'old' > "${BATS_TEST_TMPDIR}/dest"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  files::move "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'new' ]]
}

@test "move: src == dest dies" {
  : > "${BATS_TEST_TMPDIR}/x"
  run files::move "${BATS_TEST_TMPDIR}/x" "${BATS_TEST_TMPDIR}/x"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "move: missing src dies" {
  run files::move "${BATS_TEST_TMPDIR}/nope" "${BATS_TEST_TMPDIR}/dest"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "move: missing parent of dest auto-created" {
  : > "${BATS_TEST_TMPDIR}/src"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  files::move "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/a/b/dest"
  [[ -f "${BATS_TEST_TMPDIR}/a/b/dest" ]]
}

@test "move: dies with 1 arg" {
  run files::move 'a'
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "move: different dest with prompt rejected -> both files preserved" {
  printf '%s\n' 'new' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'old' > "${BATS_TEST_TMPDIR}/dest"
  run files::move "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/src")" == 'new' ]]
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'old' ]]
}

@test "move: nonexistent dest with prompt rejected -> src stays put" {
  printf '%s\n' 'data' > "${BATS_TEST_TMPDIR}/src"
  run files::move "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/src")" == 'data' ]]
  [[ ! -e "${BATS_TEST_TMPDIR}/dest" ]]
}

# ---------- move variants ----------

@test "move_quiet: no log lines" {
  : > "${BATS_TEST_TMPDIR}/src"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run --separate-stderr files::move_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  assert_success
  refute_stderr --partial 'Moving'
  [[ ! -e "${BATS_TEST_TMPDIR}/src" ]]
  [[ -f "${BATS_TEST_TMPDIR}/dest" ]]
}

@test "move_no_prompt: no auto-answer needed, overwrites unconditionally" {
  printf '%s\n' 'new' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'old' > "${BATS_TEST_TMPDIR}/dest"
  unset SCRIPTS_AUTO_ANSWER || true
  files::move_no_prompt "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'new' ]]
}

@test "move_no_prompt: src == dest dies" {
  : > "${BATS_TEST_TMPDIR}/x"
  run files::move_no_prompt "${BATS_TEST_TMPDIR}/x" "${BATS_TEST_TMPDIR}/x"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "move_no_prompt_quiet: no log lines and unconditional overwrite" {
  : > "${BATS_TEST_TMPDIR}/src"
  : > "${BATS_TEST_TMPDIR}/dest"
  unset SCRIPTS_AUTO_ANSWER || true
  run --separate-stderr files::move_no_prompt_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  assert_success
  refute_stderr --partial 'Moving'
  [[ ! -e "${BATS_TEST_TMPDIR}/src" ]]
}

@test "move_quiet: src == dest dies" {
  : > "${BATS_TEST_TMPDIR}/x"
  run files::move_quiet "${BATS_TEST_TMPDIR}/x" "${BATS_TEST_TMPDIR}/x"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "move_quiet: byte-identical dest -> src removed, no prompt" {
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/dest"
  run files::move_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  assert_success
  [[ ! -e "${BATS_TEST_TMPDIR}/src" ]]
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'same' ]]
}

@test "move_quiet: different dest with prompt rejected -> both files preserved" {
  printf '%s\n' 'new' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'old' > "${BATS_TEST_TMPDIR}/dest"
  run files::move_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/src")" == 'new' ]]
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'old' ]]
}

@test "move_quiet: nonexistent dest with prompt rejected -> src stays put" {
  printf '%s\n' 'data' > "${BATS_TEST_TMPDIR}/src"
  run files::move_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/src")" == 'data' ]]
  [[ ! -e "${BATS_TEST_TMPDIR}/dest" ]]
}

@test "move_no_prompt_quiet: src == dest dies" {
  : > "${BATS_TEST_TMPDIR}/x"
  run files::move_no_prompt_quiet "${BATS_TEST_TMPDIR}/x" "${BATS_TEST_TMPDIR}/x"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "move_quiet: dies with 1 arg" {
  run files::move_quiet 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "move_no_prompt: dies with 1 arg" {
  run files::move_no_prompt 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "move_no_prompt_quiet: dies with 1 arg" {
  run files::move_no_prompt_quiet 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

# ---------- files::copy ----------

@test "copy: nonexistent dest auto-Y -> creates copy, src remains" {
  printf '%s\n' 'data' > "${BATS_TEST_TMPDIR}/src"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  files::copy "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  [[ -f "${BATS_TEST_TMPDIR}/src" ]]
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'data' ]]
}

@test "copy: byte-identical dest -> short-circuit silently" {
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/dest"
  run files::copy "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  assert_success
  [[ -f "${BATS_TEST_TMPDIR}/src" ]]
}

@test "copy: src == dest dies" {
  : > "${BATS_TEST_TMPDIR}/x"
  run files::copy "${BATS_TEST_TMPDIR}/x" "${BATS_TEST_TMPDIR}/x"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "copy: missing src dies" {
  run files::copy "${BATS_TEST_TMPDIR}/nope" "${BATS_TEST_TMPDIR}/dest"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "copy_quiet: no log lines" {
  : > "${BATS_TEST_TMPDIR}/src"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run --separate-stderr files::copy_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  assert_success
  refute_stderr --partial 'Copying'
  [[ -f "${BATS_TEST_TMPDIR}/dest" ]]
}

@test "copy: different dest with prompt rejected -> dest preserved" {
  printf '%s\n' 'new' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'old' > "${BATS_TEST_TMPDIR}/dest"
  run files::copy "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'old' ]]
}

@test "copy: nonexistent dest with prompt rejected -> nothing created" {
  printf '%s\n' 'data' > "${BATS_TEST_TMPDIR}/src"
  run files::copy "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ ! -e "${BATS_TEST_TMPDIR}/dest" ]]
}

@test "copy_quiet: src == dest dies" {
  : > "${BATS_TEST_TMPDIR}/x"
  run files::copy_quiet "${BATS_TEST_TMPDIR}/x" "${BATS_TEST_TMPDIR}/x"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "copy_quiet: byte-identical dest -> short-circuits, src preserved" {
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'same' > "${BATS_TEST_TMPDIR}/dest"
  run files::copy_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest"
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/src")" == 'same' ]]
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'same' ]]
}

@test "copy_quiet: different dest with prompt rejected -> dest preserved" {
  printf '%s\n' 'new' > "${BATS_TEST_TMPDIR}/src"
  printf '%s\n' 'old' > "${BATS_TEST_TMPDIR}/dest"
  run files::copy_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ "$(< "${BATS_TEST_TMPDIR}/dest")" == 'old' ]]
}

@test "copy_quiet: nonexistent dest with prompt rejected -> nothing created" {
  printf '%s\n' 'data' > "${BATS_TEST_TMPDIR}/src"
  run files::copy_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ ! -e "${BATS_TEST_TMPDIR}/dest" ]]
}

@test "copy: dies with 1 arg" {
  run files::copy 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "copy_quiet: dies with 1 arg" {
  run files::copy_quiet 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

# ---------- files::append_to ----------

@test "append_to: appends to existing file" {
  printf '%s\n' 'first' > "${BATS_TEST_TMPDIR}/f"
  files::append_to "${BATS_TEST_TMPDIR}/f" 'second'
  [[ "$(< "${BATS_TEST_TMPDIR}/f")" == $'first\nsecond' ]]
}

@test "append_to: creates file if missing" {
  files::append_to "${BATS_TEST_TMPDIR}/new" 'content'
  [[ -f "${BATS_TEST_TMPDIR}/new" ]]
  [[ "$(< "${BATS_TEST_TMPDIR}/new")" == 'content' ]]
}

@test "append_to: parent dir auto-created" {
  files::append_to "${BATS_TEST_TMPDIR}/a/b/f" 'content'
  [[ -f "${BATS_TEST_TMPDIR}/a/b/f" ]]
}

@test "append_to: emits Appending/Appended log lines" {
  run --separate-stderr files::append_to "${BATS_TEST_TMPDIR}/f" 'content'
  assert_success
  assert_stderr --partial 'Appending'
  assert_stderr --partial 'Appended'
}

@test "append_to_quiet: no log lines" {
  run --separate-stderr files::append_to_quiet "${BATS_TEST_TMPDIR}/f" 'content'
  assert_success
  refute_stderr --partial 'Appending'
  refute_stderr --partial 'Appended'
  [[ "$(< "${BATS_TEST_TMPDIR}/f")" == 'content' ]]
}

@test "append_to: dies with 1 arg" {
  run files::append_to 'a'
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "append_to_quiet: dies with 1 arg" {
  run files::append_to_quiet 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

# ---------- files::create_temp ----------

@test "create_temp: sets named variable to a path that exists" {
  local temp_path
  files::create_temp temp_path
  [[ -f "${temp_path}" ]]
}

@test "create_temp: created file is empty" {
  local temp_path
  files::create_temp temp_path
  [[ ! -s "${temp_path}" ]]
}

@test "create_temp: two sequential calls produce distinct paths" {
  local path_a path_b
  files::create_temp path_a
  files::create_temp path_b
  [[ "${path_a}" != "${path_b}" ]]
}

@test "create_temp: created file persists after the calling shell exits" {
  # The helper deliberately does NOT install a cleanup trap — /tmp is managed by
  # the OS, so the temp file is expected to outlive the process that created it
  # and only get reclaimed by tmpfs wipe or systemd-tmpfiles age policy.
  local temp_path
  temp_path="$(bash -c "
    source '${SCRIPTS_DIR}/functions/args.bash'
    source '${SCRIPTS_DIR}/functions/files.bash'
    files::create_temp p
    printf '%s\n' \"\${p}\"
  ")"
  [[ -f "${temp_path}" ]]
  rm --force -- "${temp_path}"
}

@test "create_temp: dies with no args" {
  run files::create_temp
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "create_temp: dies with 2 args" {
  run files::create_temp 'a' 'b'
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

# ---------- root_* family (Phase G) ----------

setup_files_root_helpers() {
  load '../test_helper/path_shim'
  # shellcheck disable=SC1091
  source "${REPO_DIR}/test/test_helper/cli_shim.bash"
  cli_shim::install_passthrough_sudo
}

@test "root_write: writes new file via sudo passthrough" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/out"
  run files::root_write "${target}" 'hello'
  assert_success
  [[ "$(< "${target}")" == 'hello' ]]
  assert_output --partial "Writing ${target}"
}

@test "root_write: skips when content identical" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'hello\n' > "${target}"
  run files::root_write "${target}" 'hello'
  assert_success
  refute_output --partial 'Writing'
}

@test "root_write: overwrites when confirm=y" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'old\n' > "${target}"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run files::root_write "${target}" 'new'
  assert_success
  [[ "$(< "${target}")" == 'new' ]]
}

@test "root_write: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_write 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_write_quiet: writes without log noise" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/out"
  run files::root_write_quiet "${target}" 'hello'
  assert_success
  [[ "$(< "${target}")" == 'hello' ]]
  refute_output --partial 'Writing'
}

@test "root_write: different content with prompt rejected -> preserves old" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'old\n' > "${target}"
  run files::root_write "${target}" 'new' <<< 'n'
  assert_success
  [[ "$(< "${target}")" == 'old' ]]
}

@test "root_write_quiet: identical content short-circuits" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'same\n' > "${target}"
  run files::root_write_quiet "${target}" 'same'
  assert_success
  [[ "$(< "${target}")" == 'same' ]]
}

@test "root_write_quiet: different content with prompt rejected -> preserves old" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'old\n' > "${target}"
  run files::root_write_quiet "${target}" 'new' <<< 'n'
  assert_success
  [[ "$(< "${target}")" == 'old' ]]
}

@test "root_write_quiet: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_write_quiet 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_cat: readable file is read without sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' 'from-sudo' 1
  local target="${BATS_TEST_TMPDIR}/readable"
  printf 'plain\n' > "${target}"
  run files::root_cat "${target}"
  assert_success
  assert_output 'plain'
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_cat: unreadable file is read through sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' 'from-sudo'
  local target="${BATS_TEST_TMPDIR}/unreadable"
  printf 'secret\n' > "${target}"
  chmod 000 "${target}"
  run files::root_cat "${target}"
  assert_success
  assert_output 'from-sudo'
  run cli_shim::calls 'sudo'
  assert_output "cat ${target}"
}

@test "root_cat: missing file fails" {
  setup_files_root_helpers
  cli_shim::install_passthrough_sudo
  run files::root_cat "${BATS_TEST_TMPDIR}/missing"
  assert_failure 1
}

@test "root_cat: dies with no args" {
  setup_files_root_helpers
  run files::root_cat < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "root_cat: dies with 2 args" {
  setup_files_root_helpers
  run files::root_cat 'a0' 'a1' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "root_write_no_prompt: identical readable file needs no sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' '' 1
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'hello\n' > "${target}"
  run files::root_write_no_prompt "${target}" 'hello' < /dev/null
  assert_success
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_write_no_prompt: writes new file and creates parent dir" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/sub/out"
  run files::root_write_no_prompt "${target}" 'hello' < /dev/null
  assert_success
  [[ "$(< "${target}")" == 'hello' ]]
  assert_output --partial "Wrote ${target}"
}

@test "root_write_no_prompt: identical content with trailing newline -> no write" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'hello\n' > "${target}"
  run files::root_write_no_prompt "${target}" 'hello' < /dev/null
  assert_success
  refute_output --partial 'Writing'
}

@test "root_write_no_prompt: different content overwrites without prompting" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'old\n' > "${target}"
  run files::root_write_no_prompt "${target}" 'new' < /dev/null
  assert_success
  [[ "$(< "${target}")" == 'new' ]]
  refute_output --partial 'Overwrite?'
}

@test "root_write_no_prompt: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_write_no_prompt 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_write_no_prompt: dies with 3 args" {
  setup_files_root_helpers
  run files::root_write_no_prompt 'a0' 'a1' 'a2' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_append_to: appends to file via sudo passthrough" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/log"
  printf 'line1\n' > "${target}"
  run files::root_append_to "${target}" 'line2'
  assert_success
  run cat "${target}"
  assert_line --index 0 'line1'
  assert_line --index 1 'line2'
}

@test "root_append_to: creates file when missing" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/new/log"
  run files::root_append_to "${target}" 'line1'
  assert_success
  [[ "$(< "${target}")" == 'line1' ]]
}

@test "root_append_to: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_append_to 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_append_to_quiet: appends without log noise" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/log"
  printf 'line1\n' > "${target}"
  run files::root_append_to_quiet "${target}" 'line2'
  assert_success
  refute_output --partial 'Appending'
}

@test "root_append_to_quiet: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_append_to_quiet 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_move: moves file via sudo passthrough when confirm=y" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'data\n' > "${src}"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run files::root_move "${src}" "${dest}"
  assert_success
  [[ ! -f "${src}" ]]
  [[ "$(< "${dest}")" == 'data' ]]
  assert_output --partial "Moving: ${src} -> ${dest}"
}

@test "root_move: deletes src when dest is byte-identical" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'same\n' > "${src}"
  printf 'same\n' > "${dest}"
  run files::root_move "${src}" "${dest}"
  assert_success
  [[ ! -f "${src}" ]]
}

@test "root_move: dies when src missing" {
  setup_files_root_helpers
  run files::root_move "${BATS_TEST_TMPDIR}/nope" "${BATS_TEST_TMPDIR}/dest"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "root_move: dies when src and dest are same" {
  setup_files_root_helpers
  local p="${BATS_TEST_TMPDIR}/p"
  printf 'x\n' > "${p}"
  run files::root_move "${p}" "${p}"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "root_move: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_move 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_move_quiet: moves without log noise" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'data\n' > "${src}"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run files::root_move_quiet "${src}" "${dest}"
  assert_success
  refute_output --partial 'Moving'
}

@test "root_move: different dest with prompt rejected -> both files preserved" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'new\n' > "${src}"
  printf 'old\n' > "${dest}"
  run files::root_move "${src}" "${dest}" <<< 'n'
  assert_success
  [[ "$(< "${src}")" == 'new' ]]
  [[ "$(< "${dest}")" == 'old' ]]
}

@test "root_move: nonexistent dest with prompt rejected -> src stays put" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  printf 'data\n' > "${src}"
  run files::root_move "${src}" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ "$(< "${src}")" == 'data' ]]
  [[ ! -e "${BATS_TEST_TMPDIR}/dest" ]]
}

@test "root_move_quiet: src == dest dies" {
  setup_files_root_helpers
  local p="${BATS_TEST_TMPDIR}/p"
  printf 'x\n' > "${p}"
  run files::root_move_quiet "${p}" "${p}"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "root_move_quiet: deletes src when dest is byte-identical" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'same\n' > "${src}"
  printf 'same\n' > "${dest}"
  run files::root_move_quiet "${src}" "${dest}"
  assert_success
  [[ ! -f "${src}" ]]
  [[ "$(< "${dest}")" == 'same' ]]
}

@test "root_move_quiet: different dest with prompt rejected -> both files preserved" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'new\n' > "${src}"
  printf 'old\n' > "${dest}"
  run files::root_move_quiet "${src}" "${dest}" <<< 'n'
  assert_success
  [[ "$(< "${src}")" == 'new' ]]
  [[ "$(< "${dest}")" == 'old' ]]
}

@test "root_move_quiet: nonexistent dest with prompt rejected -> src stays put" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  printf 'data\n' > "${src}"
  run files::root_move_quiet "${src}" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ "$(< "${src}")" == 'data' ]]
  [[ ! -e "${BATS_TEST_TMPDIR}/dest" ]]
}

@test "root_move_quiet: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_move_quiet 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_copy: copies file via sudo passthrough when confirm=y" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'data\n' > "${src}"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run files::root_copy "${src}" "${dest}"
  assert_success
  [[ -f "${src}" ]]
  [[ "$(< "${dest}")" == 'data' ]]
  assert_output --partial "Copying: ${src} -> ${dest}"
}

@test "root_copy: skips when dest byte-identical" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'same\n' > "${src}"
  printf 'same\n' > "${dest}"
  run files::root_copy "${src}" "${dest}"
  assert_success
  refute_output --partial 'Copying'
}

@test "root_copy: dies when src missing" {
  setup_files_root_helpers
  run files::root_copy "${BATS_TEST_TMPDIR}/nope" "${BATS_TEST_TMPDIR}/dest"
  assert_failure
  assert_output --partial 'does not exist'
}

@test "root_copy: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_copy 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_copy_quiet: copies without log noise" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'data\n' > "${src}"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run files::root_copy_quiet "${src}" "${dest}"
  assert_success
  refute_output --partial 'Copying'
}

@test "root_copy: src == dest dies" {
  setup_files_root_helpers
  local p="${BATS_TEST_TMPDIR}/p"
  printf 'x\n' > "${p}"
  run files::root_copy "${p}" "${p}"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "root_copy: different dest with prompt rejected -> dest preserved" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'new\n' > "${src}"
  printf 'old\n' > "${dest}"
  run files::root_copy "${src}" "${dest}" <<< 'n'
  assert_success
  [[ "$(< "${dest}")" == 'old' ]]
}

@test "root_copy: nonexistent dest with prompt rejected -> nothing created" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  printf 'data\n' > "${src}"
  run files::root_copy "${src}" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ ! -e "${BATS_TEST_TMPDIR}/dest" ]]
}

@test "root_copy_quiet: src == dest dies" {
  setup_files_root_helpers
  local p="${BATS_TEST_TMPDIR}/p"
  printf 'x\n' > "${p}"
  run files::root_copy_quiet "${p}" "${p}"
  assert_failure
  assert_output --partial 'File paths are the same'
}

@test "root_copy_quiet: byte-identical dest short-circuits" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'same\n' > "${src}"
  printf 'same\n' > "${dest}"
  run files::root_copy_quiet "${src}" "${dest}"
  assert_success
  [[ "$(< "${src}")" == 'same' ]]
}

@test "root_copy_quiet: different dest with prompt rejected -> dest preserved" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  local dest="${BATS_TEST_TMPDIR}/dest"
  printf 'new\n' > "${src}"
  printf 'old\n' > "${dest}"
  run files::root_copy_quiet "${src}" "${dest}" <<< 'n'
  assert_success
  [[ "$(< "${dest}")" == 'old' ]]
}

@test "root_copy_quiet: nonexistent dest with prompt rejected -> nothing created" {
  setup_files_root_helpers
  local src="${BATS_TEST_TMPDIR}/src"
  printf 'data\n' > "${src}"
  run files::root_copy_quiet "${src}" "${BATS_TEST_TMPDIR}/dest" <<< 'n'
  assert_success
  [[ ! -e "${BATS_TEST_TMPDIR}/dest" ]]
}

@test "root_copy_quiet: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_copy_quiet 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_transform: applies sed filter to root-owned file" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/cfg"
  printf 'foo=1\nbar=2\n' > "${target}"
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run files::root_transform "${target}" sed 's/foo=1/foo=9/'
  assert_success
  run cat "${target}"
  assert_line --index 0 'foo=9'
  assert_line --index 1 'bar=2'
}

@test "root_transform: skips when filter output byte-identical" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/cfg"
  printf 'unchanged\n' > "${target}"
  run files::root_transform "${target}" cat
  assert_success
  refute_output --partial 'Copying'
  refute_output --partial 'Overwrite'
}

@test "root_transform: invokes bash function filter" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/cfg"
  printf 'a\nb\nc\n' > "${target}"
  _filter_uppercase() {
    while read -r line; do
      printf '%s\n' "${line^^}"
    done
  }
  # shellcheck disable=SC2030,SC2031
  export SCRIPTS_AUTO_ANSWER=y # intentional: export reaches child process via `run`
  run files::root_transform "${target}" _filter_uppercase
  assert_success
  run cat "${target}"
  assert_line --index 0 'A'
  assert_line --index 1 'B'
  assert_line --index 2 'C'
}

@test "root_transform: dies when target missing" {
  setup_files_root_helpers
  run files::root_transform "${BATS_TEST_TMPDIR}/nope" cat
  assert_failure
  assert_output --partial 'does not exist'
}

@test "root_transform: dies with no args" {
  setup_files_root_helpers
  run files::root_transform
  assert_failure
  assert_output --partial 'Expected at least 2 arguments'
}

@test "root_transform: dies with 1 arg" {
  setup_files_root_helpers
  local target="${BATS_TEST_TMPDIR}/cfg"
  printf 'x\n' > "${target}"
  run files::root_transform "${target}"
  assert_failure
  assert_output --partial 'Expected at least 2 arguments'
}

# ---------- files::largest_files ----------

@test "largest_files: ranks regular files by size descending, honors count" {
  mkdir -p "${BATS_TEST_TMPDIR}/t"
  head --bytes=300 /dev/zero > "${BATS_TEST_TMPDIR}/t/big"
  head --bytes=100 /dev/zero > "${BATS_TEST_TMPDIR}/t/mid"
  head --bytes=10 /dev/zero > "${BATS_TEST_TMPDIR}/t/small"
  run files::largest_files "${BATS_TEST_TMPDIR}/t" 2
  assert_success
  assert_line --index 0 --regexp '^300	.*/big$'
  assert_line --index 1 --regexp '^100	.*/mid$'
  refute_output --partial '/small'
}

@test "largest_files: dies with 0 args" {
  run files::largest_files
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "largest_files: dies with 1 arg" {
  run files::largest_files "${BATS_TEST_TMPDIR}"
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "largest_files: dies with 3 args" {
  run files::largest_files "${BATS_TEST_TMPDIR}" 5 extra
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "largest_files: empty directory yields no output" {
  mkdir -p "${BATS_TEST_TMPDIR}/empty"
  run files::largest_files "${BATS_TEST_TMPDIR}/empty" 10
  assert_success
  assert_output ''
}

# ---------- files::largest_dirs ----------

@test "largest_dirs: ranks directories by cumulative byte size descending" {
  mkdir -p "${BATS_TEST_TMPDIR}/t/heavy" "${BATS_TEST_TMPDIR}/t/light"
  head --bytes=5000 /dev/zero > "${BATS_TEST_TMPDIR}/t/heavy/f"
  head --bytes=50 /dev/zero > "${BATS_TEST_TMPDIR}/t/light/f"
  run files::largest_dirs "${BATS_TEST_TMPDIR}/t" 10
  assert_success
  heavy_idx="$(printf '%s\n' "${output}" | grep --line-number '/heavy$' | cut --delimiter=: --fields=1)"
  light_idx="$(printf '%s\n' "${output}" | grep --line-number '/light$' | cut --delimiter=: --fields=1)"
  [[ -n "${heavy_idx}" ]]
  [[ -n "${light_idx}" ]]
  [[ "${heavy_idx}" -lt "${light_idx}" ]]
}

@test "largest_dirs: dies with 0 args" {
  run files::largest_dirs
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "largest_dirs: dies with 1 arg" {
  run files::largest_dirs "${BATS_TEST_TMPDIR}"
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "largest_dirs: dies with 3 args" {
  run files::largest_dirs "${BATS_TEST_TMPDIR}" 5 extra
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

# ---------- files::largest_all ----------

@test "largest_all: includes both files and directories" {
  mkdir -p "${BATS_TEST_TMPDIR}/t/sub"
  head --bytes=400 /dev/zero > "${BATS_TEST_TMPDIR}/t/sub/file"
  run files::largest_all "${BATS_TEST_TMPDIR}/t" 50
  assert_success
  assert_output --partial '/sub/file'
  assert_output --partial '/sub'
}

@test "largest_all: dies with 0 args" {
  run files::largest_all
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "largest_all: dies with 1 arg" {
  run files::largest_all "${BATS_TEST_TMPDIR}"
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "largest_all: dies with 3 args" {
  run files::largest_all "${BATS_TEST_TMPDIR}" 5 extra
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

# ---------- files::find_duplicates ----------

@test "find_duplicates: groups identical-content files, skips unique files" {
  mkdir -p "${BATS_TEST_TMPDIR}/d"
  printf 'same\n' > "${BATS_TEST_TMPDIR}/d/a"
  printf 'same\n' > "${BATS_TEST_TMPDIR}/d/b"
  printf 'unique\n' > "${BATS_TEST_TMPDIR}/d/c"
  run files::find_duplicates "${BATS_TEST_TMPDIR}/d"
  assert_success
  assert_output --partial '/d/a'
  assert_output --partial '/d/b'
  refute_output --partial '/d/c'
}

@test "find_duplicates: same size but different content are not grouped" {
  mkdir -p "${BATS_TEST_TMPDIR}/d"
  printf 'AAAA\n' > "${BATS_TEST_TMPDIR}/d/x"
  printf 'BBBB\n' > "${BATS_TEST_TMPDIR}/d/y"
  run files::find_duplicates "${BATS_TEST_TMPDIR}/d"
  assert_success
  assert_output ''
}

@test "find_duplicates: output lines are size<TAB>hash<TAB>path" {
  mkdir -p "${BATS_TEST_TMPDIR}/d"
  printf 'dup\n' > "${BATS_TEST_TMPDIR}/d/a"
  printf 'dup\n' > "${BATS_TEST_TMPDIR}/d/b"
  run files::find_duplicates "${BATS_TEST_TMPDIR}/d"
  assert_success
  assert_line --index 0 --regexp '^[0-9]+	[0-9a-f]{64}	'
}

@test "find_duplicates: empty output when no duplicates" {
  mkdir -p "${BATS_TEST_TMPDIR}/d"
  printf 'only\n' > "${BATS_TEST_TMPDIR}/d/one"
  run files::find_duplicates "${BATS_TEST_TMPDIR}/d"
  assert_success
  assert_output ''
}

@test "find_duplicates: empty output for empty directory" {
  mkdir -p "${BATS_TEST_TMPDIR}/empty"
  run files::find_duplicates "${BATS_TEST_TMPDIR}/empty"
  assert_success
  assert_output ''
}

@test "find_duplicates: dies with 2 args" {
  run files::find_duplicates a b
  assert_failure
  assert_output --partial 'Expected at most 1 argument'
}

@test "find_duplicates: no args scans the current directory" {
  mkdir -p "${BATS_TEST_TMPDIR}/cwd"
  cd "${BATS_TEST_TMPDIR}/cwd"
  printf 'same\n' > a
  printf 'same\n' > b
  run files::find_duplicates
  assert_success
  assert_output --partial 'a'
  assert_output --partial 'b'
}

# ---------- files::plan_renames ----------

@test "plan_renames: emits old<TAB>new for a matching basename" {
  cd "${BATS_TEST_TMPDIR}"
  printf x > foo1.txt
  run files::plan_renames 'foo' 'bar' foo1.txt
  assert_success
  assert_output $'foo1.txt\tbar1.txt'
}

@test "plan_renames: skips file when pattern does not change the name" {
  cd "${BATS_TEST_TMPDIR}"
  printf x > keep.txt
  run files::plan_renames 'zzz' 'qqq' keep.txt
  assert_success
  assert_output ''
}

@test "plan_renames: warns and skips when destination already exists" {
  cd "${BATS_TEST_TMPDIR}"
  printf x > a.txt
  printf x > b.txt
  run files::plan_renames 'a' 'b' a.txt
  assert_success
  refute_output --partial $'a.txt\tb.txt'
  assert_output --partial 'destination exists'
}

@test "plan_renames: warns and skips intra-batch duplicate targets" {
  cd "${BATS_TEST_TMPDIR}"
  printf x > one_a.txt
  printf x > one_b.txt
  run files::plan_renames '_[ab]' '' one_a.txt one_b.txt
  assert_success
  assert_output --partial $'one_a.txt\tone.txt'
  assert_output --partial 'duplicate target'
}

@test "plan_renames: dies when pattern contains a slash" {
  cd "${BATS_TEST_TMPDIR}"
  printf x > f.txt
  run files::plan_renames 'a/b' 'c' f.txt
  assert_failure
  assert_output --partial "must not contain"
}

@test "plan_renames: applies only to basename, never the directory" {
  mkdir -p "${BATS_TEST_TMPDIR}/foo"
  printf x > "${BATS_TEST_TMPDIR}/foo/foo.txt"
  run files::plan_renames 'foo' 'bar' "${BATS_TEST_TMPDIR}/foo/foo.txt"
  assert_success
  assert_output --partial "${BATS_TEST_TMPDIR}/foo/bar.txt"
  refute_output --partial "${BATS_TEST_TMPDIR}/bar/"
}

@test "plan_renames: warns and skips a nonexistent source file" {
  cd "${BATS_TEST_TMPDIR}"
  printf x > real.txt
  run files::plan_renames 'real' 'renamed' real.txt ghost.txt
  assert_success
  assert_output --partial $'real.txt\trenamed.txt'
  assert_output --partial 'source does not exist'
  refute_output --partial 'ghost'$'\t'
}

@test "plan_renames: dies with fewer than 3 args" {
  run files::plan_renames 'a' 'b'
  assert_failure
  assert_output --partial 'Expected at least 3 arguments'
}

# ---------- files::largest_dirs / files::largest_all — empty-directory edge cases ----------

@test "largest_dirs: empty directory yields a single zero-byte row for the dir" {
  mkdir -p "${BATS_TEST_TMPDIR}/empty"
  run files::largest_dirs "${BATS_TEST_TMPDIR}/empty" 10
  assert_success
  assert_line --index 0 --regexp '^0	.*/empty$'
}

@test "largest_all: empty directory yields a single zero-byte row for the dir" {
  mkdir -p "${BATS_TEST_TMPDIR}/empty"
  run files::largest_all "${BATS_TEST_TMPDIR}/empty" 10
  assert_success
  assert_line --index 0 --regexp '^0	.*/empty$'
}

@test "create_temp: the reserved out-variable nameref name is refused" {
  run --separate-stderr files::create_temp '__files_create_temp_ref'
  assert_failure 1
  assert_stderr --partial "out-parameter may not be named '__files_create_temp_ref'"
}

@test "create_temp: a caller variable named _files_create_temp_var works" {
  # _files_create_temp_var was the internal nameref name before the convention.
  local _files_create_temp_var=''
  files::create_temp _files_create_temp_var
  assert [ -f "${_files_create_temp_var}" ]
}

# ---------- root reads without sudo ----------

@test "root_exists: readable file -> true without sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' '' 1
  local target="${BATS_TEST_TMPDIR}/f"
  : > "${target}"
  run files::root_exists "${target}"
  assert_success
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_exists: file not visible to the user -> asks sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' ''
  local target="${BATS_TEST_TMPDIR}/hidden"
  run files::root_exists "${target}"
  assert_success
  run cli_shim::calls 'sudo'
  assert_output "test -f ${target}"
}

@test "root_exists: missing file -> false" {
  setup_files_root_helpers
  cli_shim::install_passthrough_sudo
  run files::root_exists "${BATS_TEST_TMPDIR}/missing"
  assert_failure 1
}

@test "root_exists: dies with no args" {
  setup_files_root_helpers
  run files::root_exists < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "root_exists: dies with 2 args" {
  setup_files_root_helpers
  run files::root_exists 'a0' 'a1' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 1 argument'
}

@test "root_identical: readable identical files -> true without sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' '' 1
  printf 'same\n' > "${BATS_TEST_TMPDIR}/a"
  printf 'same\n' > "${BATS_TEST_TMPDIR}/b"
  run files::root_identical "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/b"
  assert_success
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_identical: readable files differing only in a trailing newline -> false" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' '' 1
  printf 'same\n' > "${BATS_TEST_TMPDIR}/a"
  printf 'same' > "${BATS_TEST_TMPDIR}/b"
  run files::root_identical "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/b"
  assert_failure 1
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_identical: unreadable file -> compares through sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' ''
  printf 'same\n' > "${BATS_TEST_TMPDIR}/a"
  printf 'same\n' > "${BATS_TEST_TMPDIR}/b"
  chmod 000 "${BATS_TEST_TMPDIR}/b"
  run files::root_identical "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/b"
  assert_success
  run cli_shim::calls 'sudo'
  assert_output "cmp --silent ${BATS_TEST_TMPDIR}/a ${BATS_TEST_TMPDIR}/b"
}

@test "root_identical: dies with 1 arg" {
  setup_files_root_helpers
  run files::root_identical 'a0' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_identical: dies with 3 args" {
  setup_files_root_helpers
  run files::root_identical 'a0' 'a1' 'a2' < /dev/null
  assert_failure
  assert_output --partial 'Expected exactly 2 arguments'
}

@test "root_write: identical readable file needs no sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' '' 1
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'hello\n' > "${target}"
  run files::root_write "${target}" 'hello' < /dev/null
  assert_success
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_write_quiet: identical readable file needs no sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' '' 1
  local target="${BATS_TEST_TMPDIR}/out"
  printf 'hello\n' > "${target}"
  run files::root_write_quiet "${target}" 'hello' < /dev/null
  assert_success
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_copy: identical readable dest needs no sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' '' 1
  printf 'same\n' > "${BATS_TEST_TMPDIR}/src"
  printf 'same\n' > "${BATS_TEST_TMPDIR}/dest"
  run files::root_copy "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" < /dev/null
  assert_success
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_copy_quiet: identical readable dest needs no sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' '' 1
  printf 'same\n' > "${BATS_TEST_TMPDIR}/src"
  printf 'same\n' > "${BATS_TEST_TMPDIR}/dest"
  run files::root_copy_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" < /dev/null
  assert_success
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_move: identical readable dest uses sudo only to remove src" {
  setup_files_root_helpers
  cli_shim::record 'sudo'
  printf 'same\n' > "${BATS_TEST_TMPDIR}/src"
  printf 'same\n' > "${BATS_TEST_TMPDIR}/dest"
  run files::root_move "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" < /dev/null
  assert_success
  run cli_shim::calls 'sudo'
  assert_output "rm --force -- ${BATS_TEST_TMPDIR}/src"
}

@test "root_move_quiet: identical readable dest uses sudo only to remove src" {
  setup_files_root_helpers
  cli_shim::record 'sudo'
  printf 'same\n' > "${BATS_TEST_TMPDIR}/src"
  printf 'same\n' > "${BATS_TEST_TMPDIR}/dest"
  run files::root_move_quiet "${BATS_TEST_TMPDIR}/src" "${BATS_TEST_TMPDIR}/dest" < /dev/null
  assert_success
  run cli_shim::calls 'sudo'
  assert_output "rm --force -- ${BATS_TEST_TMPDIR}/src"
}

@test "root_transform: unchanged readable file needs no sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' '' 1
  local target="${BATS_TEST_TMPDIR}/cfg"
  printf 'unchanged\n' > "${target}"
  run files::root_transform "${target}" cat < /dev/null
  assert_success
  run cli_shim::call_count 'sudo'
  assert_output '0'
}

@test "root_identical: unreadable first file -> compares through sudo" {
  setup_files_root_helpers
  cli_shim::record_with_output 'sudo' ''
  printf 'same\n' > "${BATS_TEST_TMPDIR}/a"
  printf 'same\n' > "${BATS_TEST_TMPDIR}/b"
  chmod 000 "${BATS_TEST_TMPDIR}/a"
  run files::root_identical "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/b"
  assert_success
  run cli_shim::calls 'sudo'
  assert_output "cmp --silent ${BATS_TEST_TMPDIR}/a ${BATS_TEST_TMPDIR}/b"
}

@test "root_identical: missing file -> exit 2" {
  setup_files_root_helpers
  cli_shim::install_passthrough_sudo
  printf 'same\n' > "${BATS_TEST_TMPDIR}/a"
  run files::root_identical "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/missing"
  assert_failure 2
}
