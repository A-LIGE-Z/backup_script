use jni::objects::{JClass, JString};
use jni::sys::jstring;
use jni::JNIEnv;

fn java_string(mut env: JNIEnv, value: String) -> jstring {
    env.new_string(value)
        .expect("failed to allocate Java string")
        .into_raw()
}

#[no_mangle]
pub extern "system" fn Java_com_yawasau_backupscript_NativeBridge_defaultConfig(
    env: JNIEnv,
    _class: JClass,
) -> jstring {
    let config = r#"# backup_settings.conf
# This file mirrors the original YAWAsau/backup_script style and can be edited in-app.
BACKUP_DIR="/sdcard/BackupScript"
ENABLE_APP_DATA=true
ENABLE_OBB=true
ENABLE_PERMISSIONS=true
ENABLE_SSAID=true
ENABLE_WIFI=false
REMOTE_TYPE="none"
REMOTE_URL=""
"#;
    java_string(env, config.to_string())
}

#[no_mangle]
pub extern "system" fn Java_com_yawasau_backupscript_NativeBridge_buildCommand(
    mut env: JNIEnv,
    _class: JClass,
    script_dir: JString,
    mode: JString,
) -> jstring {
    let script_dir: String = env
        .get_string(&script_dir)
        .expect("invalid script dir")
        .into();
    let mode: String = env.get_string(&mode).expect("invalid mode").into();
    let action = match mode.as_str() {
        "restore" => "restore",
        "check" => "check",
        _ => "backup",
    };

    let command = format!(
        "cd '{}' && export BACKUP_APP_ANDROID=1 && sh ./start.sh {}",
        shell_quote(&script_dir),
        action
    );
    java_string(env, command)
}

#[no_mangle]
pub extern "system" fn Java_com_yawasau_backupscript_NativeBridge_describeMode(
    mut env: JNIEnv,
    _class: JClass,
    mode: JString,
) -> jstring {
    let mode: String = env.get_string(&mode).expect("invalid mode").into();
    let text = match mode.as_str() {
        "restore" => "Restore app data, permissions, SSAID, OBB and optional remote payloads.",
        "check" => "Check root shell access and script availability.",
        _ => "Backup selected Android app data using the bundled root shell script.",
    };
    java_string(env, text.to_string())
}

fn shell_quote(input: &str) -> String {
    input.replace('\'', "'\"'\"'")
}

#[cfg(test)]
mod tests {
    use super::shell_quote;

    #[test]
    fn quotes_single_quotes() {
        assert_eq!(shell_quote("a'b"), "a'\"'\"'b");
    }
}
