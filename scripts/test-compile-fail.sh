#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
export BLOOD_JOBS="${BLOOD_JOBS:-2}"
export BLOOD_TOOLCHAIN="${BLOOD_TOOLCHAIN:-0.0.26}"

if [[ -n "${BLOOD:-}" ]]; then
    blood_bin="$BLOOD"
else
    path_blood="$(command -v blood 2>/dev/null || true)"
    path_ver=""
    if [[ -n "$path_blood" ]]; then
        path_ver="$("$path_blood" --version 2>/dev/null || true)"
    fi
    if [[ "$path_ver" == *"blood ${BLOOD_TOOLCHAIN}"* ]]; then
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
    local output
    if output="$(cd "$ws_dir" && "$blood_bin" --db "$tmp_dir/.store" check probe 2>&1)"; then
        echo "PASS [positive control] $label"
        pass_count=$((pass_count + 1))
    else
        echo "FAIL [positive control] $label failed unexpectedly:" >&2
        echo "$output" >&2
        fail_count=$((fail_count + 1))
    fi
}

run_negative() {
    local label="$1"
    local expected_token="$2"
    local lib_blood="$3"
    write_probe "$lib_blood"
    local output
    local rc=0
    set +e
    output="$(cd "$ws_dir" && "$blood_bin" --db "$tmp_dir/.store" check probe 2>&1)"
    rc=$?
    set -e
    if [[ "$rc" -eq 0 ]]; then
        echo "FAIL [compile-fail] $label unexpectedly compiled" >&2
        echo "$output" >&2
        fail_count=$((fail_count + 1))
        return
    fi
    if [[ "$output" == *"$expected_token"* ]]; then
        echo "PASS [compile-fail] $label rejected with $expected_token"
        pass_count=$((pass_count + 1))
    else
        echo "FAIL [compile-fail] $label failed, but without expected diagnostic '$expected_token':" >&2
        echo "$output" >&2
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

echo "Compile-fail proof summary: $pass_count passed, $fail_count failed"
[[ "$fail_count" -eq 0 ]]
