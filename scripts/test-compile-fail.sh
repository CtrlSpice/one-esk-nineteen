#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
export BLOOD_JOBS="${BLOOD_JOBS:-2}"
export BLOOD_TOOLCHAIN="${BLOOD_TOOLCHAIN:-0.0.26}"

if ! command -v jq >/dev/null 2>&1; then
    echo "FAIL [setup] jq is required for structured JSON diagnostic verification" >&2
    exit 1
fi

if [[ -n "${BLOOD:-}" ]]; then
    blood_bin="$BLOOD"
else
    path_blood="$(command -v blood 2>/dev/null || true)"
    path_ver=""
    path_prog=""
    path_num=""
    if [[ -n "$path_blood" ]]; then
        path_ver="$("$path_blood" --version 2>/dev/null || true)"
        if [[ -n "$path_ver" ]]; then
            read -r path_prog path_num _ <<< "$path_ver"
        fi
    fi
    if [[ "$path_prog" == "blood" && "$path_num" == "$BLOOD_TOOLCHAIN" ]]; then
        blood_bin="$path_blood"
    elif [[ -x "$HOME/.blood/toolchains/v${BLOOD_TOOLCHAIN}/blood" ]]; then
        blood_bin="$HOME/.blood/toolchains/v${BLOOD_TOOLCHAIN}/blood"
    elif [[ -n "$path_blood" ]]; then
        blood_bin="$path_blood"
    else
        blood_bin="$HOME/.blood/bin/blood"
    fi
fi

tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/one-esk-nineteen-compile-fail.XXXXXX")"
trap 'rm -rf "$tmp_dir"' EXIT

ws_dir="$tmp_dir/ws"
mkdir -p "$ws_dir/pkg/kinematics" "$ws_dir/probe"
tar -C "$repo_root/pkg/kinematics" --exclude='.blood' -cf - . | tar -C "$ws_dir/pkg/kinematics" -xf -
if [[ -f "$repo_root/package.lock" ]]; then
    cp "$repo_root/package.lock" "$ws_dir/package.lock"
fi
if [[ -d "$repo_root/.blood/pkgs" ]]; then
    mkdir -p "$ws_dir/.blood"
    ln -s "$repo_root/.blood/pkgs" "$ws_dir/.blood/pkgs"
fi

cat >"$ws_dir/workspace.blood" <<EOF
Workspace {
    toolchain: "${BLOOD_TOOLCHAIN}"
    members: [
        "pkg/kinematics"
        "probe"
    ]
    grants: []
}
EOF

pass_count=0
fail_count=0

write_probe() {
    local lib_blood="$1"
    rm -rf "$ws_dir/probe"
    mkdir -p "$ws_dir/probe"
    cat >"$ws_dir/probe/package.blood" <<'EOF'
Package {
    name: "probe"
    caps: []
    deps: [
        Dep { name: "kinematics" }
    ]
}
EOF
    printf '%s\n' "$lib_blood" >"$ws_dir/probe/lib.blood"
}

run_positive() {
    local label="$1"
    local lib_blood="$2"
    write_probe "$lib_blood"
    local json_out=""
    local err_file="$tmp_dir/probe.stderr"
    local rc=0
    set +e
    json_out="$(cd "$ws_dir" && "$blood_bin" --db "$tmp_dir/.store" check --json probe 2>"$err_file")"
    rc=$?
    set -e
    if [[ "$rc" -eq 0 ]] && printf '%s\n' "$json_out" | jq -e '.ok == true and .stage == "check" and ((.diagnostics | length) == 0)' >/dev/null 2>&1; then
        echo "PASS [positive control] $label"
        pass_count=$((pass_count + 1))
    else
        echo "FAIL [positive control] $label failed unexpectedly (exit $rc):" >&2
        echo "$json_out" >&2
        cat "$err_file" >&2
        fail_count=$((fail_count + 1))
    fi
}

run_negative() {
    local label="$1"
    local expected_code="$2"
    local lib_blood="$3"
    write_probe "$lib_blood"
    local json_out=""
    local err_file="$tmp_dir/probe.stderr"
    local rc=0
    set +e
    json_out="$(cd "$ws_dir" && "$blood_bin" --db "$tmp_dir/.store" check --json probe 2>"$err_file")"
    rc=$?
    set -e
    if [[ "$rc" -eq 0 ]]; then
        echo "FAIL [compile-fail] $label unexpectedly compiled" >&2
        echo "$json_out" >&2
        fail_count=$((fail_count + 1))
        return
    fi

    # Blood 0.0.26 emits structured JSON with string diagnostics like
    # "[check] rejected privacy_violation: ..."; also accept object diagnostics with `.code`.
    if printf '%s\n' "$json_out" | jq -e --arg code "$expected_code" '
        def diag_code:
            if type == "object" and has("code") then (.code // "")
            elif type == "string" then ((try capture("^\\[[a-z_]+\\] rejected (?<code>[a-z_]+):") catch null).code // "")
            else "" end;
        .ok == false
        and .stage == "check"
        and ((.diagnostics | length) > 0)
        and (([.diagnostics[] | diag_code] | index("syntax_error")) == null)
        and (all(.diagnostics[]; (tostring | contains("syntax_error")) | not))
        and (([.diagnostics[] | diag_code] | index($code)) != null)
    ' >/dev/null 2>&1; then
        echo "PASS [compile-fail] $label rejected with $expected_code"
        pass_count=$((pass_count + 1))
    else
        echo "FAIL [compile-fail] $label failed, but JSON diagnostics did not confirm '$expected_code' without syntax_error:" >&2
        echo "$json_out" >&2
        cat "$err_file" >&2
        fail_count=$((fail_count + 1))
    fi
}

run_positive "kinematics_public_api_control" 'namespace probe

pub fn valid_drive(now_ms: u64) -> kinematics.WheelCommand fails { kinematics.ChassisConfigError } {
    let limits = kinematics.ChassisLimits.build(240i32, 500i32, 250u64)?
    let interlock = kinematics.SafetyInterlock.from_switches(kinematics.SafetySwitches {
        estop_active: false
        left_bumper_pressed: false
        right_bumper_pressed: false
    })
    let req = kinematics.TwistRequest.new(300i32, 500i32, now_ms)
    limits.resolve_command(req, interlock, now_ms)
}'

run_negative "forge_chassis_limits_private_fields" "privacy_violation" 'namespace probe

pub fn bypass_limits() -> kinematics.ChassisLimits {
    kinematics.ChassisLimits {
        track_width_mm: 0i32
        max_wheel_mm_per_s: 100_000i32
        watchdog_timeout_ms: 0u64
    }
}'

run_negative "read_chassis_limits_private_field" "sealed_field_read" 'namespace probe

pub fn leak_track(limits: kinematics.ChassisLimits) -> i32 {
    limits.track_width_mm
}'

run_negative "destructure_chassis_limits_private_fields" "privacy_violation" 'namespace probe

pub fn unpack_limits(limits: kinematics.ChassisLimits) -> i32 {
    let kinematics.ChassisLimits { track_width_mm, .. } = limits
    track_width_mm
}'

run_negative "assign_chassis_limits_private_field" "sealed_field_write" 'namespace probe

pub fn tamper_watchdog(limits: kinematics.ChassisLimits) -> kinematics.ChassisLimits {
    let copy = limits
    copy.watchdog_timeout_ms = 999_999u64
    copy
}'

run_negative "forge_wheel_command_private_fields" "privacy_violation" 'namespace probe

pub fn bypass_interlock() -> kinematics.WheelCommand {
    kinematics.WheelCommand {
        left_mm_per_s: 99_999i32
        right_mm_per_s: 99_999i32
        status: kinematics.CommandStatus.Active
    }
}'

run_negative "forge_wheel_command_struct_update" "privacy_violation" 'namespace probe

pub fn tamper_stopped_command(cmd: kinematics.WheelCommand) -> kinematics.WheelCommand {
    kinematics.WheelCommand {
        left_mm_per_s: 500i32
        ..cmd
    }
}'

run_negative "read_wheel_command_private_field" "sealed_field_read" 'namespace probe

pub fn leak_left_speed(cmd: kinematics.WheelCommand) -> i32 {
    cmd.left_mm_per_s
}'

run_negative "destructure_wheel_command_private_fields" "privacy_violation" 'namespace probe

pub fn unpack_command(cmd: kinematics.WheelCommand) -> i32 {
    match cmd {
        kinematics.WheelCommand { left_mm_per_s, .. } => left_mm_per_s
    }
}'

run_negative "assign_wheel_command_private_field" "sealed_field_write" 'namespace probe

pub fn tamper_left_speed(cmd: kinematics.WheelCommand) -> kinematics.WheelCommand {
    let copy = cmd
    copy.left_mm_per_s = 500i32
    copy
}'

echo "Compile-fail proof summary: $pass_count passed, $fail_count failed"
[[ "$fail_count" -eq 0 ]]
