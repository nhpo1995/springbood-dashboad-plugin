use serde_json::{Value, json};

pub fn workspace_key(path: &str) -> String {
    if let Some(unc) = path.strip_prefix(r"\\?\UNC\") {
        return format!("//{}", unc.replace('\\', "/"));
    }
    if path.starts_with(r"\\") || path.as_bytes().get(1) == Some(&b':') {
        return path.strip_prefix(r"\\?\").unwrap_or(path).replace('\\', "/");
    }
    path.to_owned()
}

fn action(label: &str, command: &str, payload: Value) -> Value {
    json!({"label":label,"command":command,"arg":payload.to_string()})
}

pub fn app_nodes(data: &Value) -> Result<Vec<Value>, String> {
    let apps = data.as_array().ok_or("expected an application list")?;
    if apps.len() > 1000 {
        return Err("more than 1000 launch targets; narrow the project scope".into());
    }
    let mut nodes = vec![
        json!({"id":"refresh","label":"Applications","description":"Spring Boot launch targets in this project","actions":[action("Refresh","refresh",json!({}))]}),
    ];
    for (index, app) in apps.iter().enumerate() {
        let id = app["id"].as_str().ok_or("launch target has no id")?;
        let name = app["name"].as_str().unwrap_or(id);
        let state = app["state"].as_str().unwrap_or("unknown");
        let busy = matches!(state, "running" | "starting" | "paused");
        let mut actions = Vec::new();
        if !busy && app["runnable"] != false {
            for (label, command) in [
                ("Run", "run"),
                ("Run with Profile", "profile"),
                ("Debug", "debug"),
            ] {
                actions.push(action(label, command, json!({"targetId":id})));
            }
        }
        if let Some(session) = app["sessionId"].as_str() {
            if busy {
                actions.push(action("Stop", "stop", json!({"sessionId":session})));
            }
            actions.push(action(
                "Show Console",
                "console",
                json!({"sessionId":session}),
            ));
            if busy {
                actions.push(action(
                    "Open in Browser",
                    "open",
                    json!({"sessionId":session}),
                ));
                actions.push(action(
                    "Inspect Live Data",
                    "inspect",
                    json!({"sessionId":session}),
                ));
            }
        }
        let hint = if app["runnable"] == false {
            " — configure a main class in Run configurations"
        } else {
            ""
        };
        nodes.push(json!({"id":format!("app-{index}"),"label":clip(name,4000),"description":clip(&format!("{} — {state}{hint}",app["module"].as_str().unwrap_or("")),4000),"actions":actions}));
    }
    if apps.is_empty() {
        nodes.push(json!({"id":"empty","label":"No Spring Boot launch targets found","description":"Add a Spring Boot run configuration or check the Maven/Gradle module and main class."}));
    }
    Ok(nodes)
}

fn clip(value: &str, max: usize) -> String {
    value.chars().take(max).collect()
}

pub fn live_nodes(data: &Value) -> Vec<Value> {
    fn node(
        id: String,
        label: String,
        value: &Value,
        depth: usize,
        remaining: &mut usize,
    ) -> Value {
        if *remaining == 0 {
            return json!({"id":id,"label":label,"description":"More data omitted"});
        }
        *remaining -= 1;
        if depth >= 8 {
            return json!({"id":id,"label":label,"description":"Expand limit reached"});
        }
        let children: Vec<Value> = match value {
            Value::Object(map) => map
                .iter()
                .take(60)
                .enumerate()
                .map(|(i, (k, v))| {
                    node(format!("{id}-{i}"), clip(k, 1000), v, depth + 1, remaining)
                })
                .collect(),
            Value::Array(items) => items
                .iter()
                .take(60)
                .enumerate()
                .map(|(i, v)| node(format!("{id}-{i}"), i.to_string(), v, depth + 1, remaining))
                .collect(),
            _ => Vec::new(),
        };
        let description = if value.is_array() || value.is_object() {
            None
        } else {
            Some(clip(&value.to_string(), 1000))
        };
        json!({"id":id,"label":label,"description":description,"children":children})
    }
    let mut remaining = 1200;
    [
        ("beans", "Beans"),
        ("mappings", "Endpoints"),
        ("env", "Properties"),
        ("memory", "Memory"),
    ]
    .into_iter()
    .enumerate()
    .map(|(i, (key, title))| {
        node(
            format!("live-{i}"),
            title.into(),
            &data[key],
            0,
            &mut remaining,
        )
    })
    .collect()
}

#[cfg(target_arch = "wasm32")]
mod component {
    use super::*;
    use std::sync::{
        Mutex,
        atomic::{AtomicU32, Ordering},
    };
    wit_bindgen::generate!({ world: "plugin", path: "wit" });
    use openidea::plugin::host::{self, NotificationLevel};

    static NEXT: AtomicU32 = AtomicU32::new(1);
    static PENDING: Mutex<Vec<(String, String, String)>> = Mutex::new(Vec::new());
    struct Dashboard;

    fn request(operation: &str, payload: &str) -> Result<(), String> {
        let workspace = workspace_key(&host::workspace_root().ok_or("Open a trusted project first")?);
        let nonce = std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .map_err(|_| "clock unavailable")?
            .as_nanos();
        let id = format!("spring-{nonce}-{}", NEXT.fetch_add(1, Ordering::Relaxed));
        let mut pending = PENDING.lock().map_err(|_| "request state unavailable")?;
        // Installed components are shared by windows: another project must not erase these replies.
        if pending.len() >= 128 {
            pending.remove(0);
        }
        host::workbench_request(operation, &id, payload)?;
        pending.push((id, workspace, operation.to_owned()));
        Ok(())
    }

    impl Guest for Dashboard {
        fn activate(_: Context) -> Result<(), String> {
            for (id, title) in [
                ("refresh", "Refresh Dashboard"),
                ("run", "Run"),
                ("profile", "Run with Profile"),
                ("debug", "Debug"),
                ("stop", "Stop"),
                ("console", "Show Console"),
                ("open", "Open in Browser"),
                ("inspect", "Inspect Live Data"),
                ("host-response", "Update Dashboard"),
            ] {
                host::register_command(
                    id,
                    &format!("Spring Boot: {title}"),
                    Some("Spring Boot Dashboard"),
                );
            }
            Ok(())
        }
        fn deactivate() {
            if let Ok(mut pending) = PENDING.lock() {
                pending.clear();
            }
        }
        fn run_command(id: String, arg: Option<String>) -> Result<Option<String>, String> {
            if id == "host-response" {
                let reply: Value =
                    serde_json::from_str(arg.as_deref().ok_or("missing host reply")?)
                        .map_err(|e| e.to_string())?;
                let request_id = reply["requestId"].as_str().ok_or("missing request id")?;
                let root = workspace_key(&host::workspace_root().ok_or("project closed")?);
                let matched = {
                    let mut pending = PENDING.lock().map_err(|_| "request state unavailable")?;
                    let pos = pending.iter().position(|(id, workspace, op)| {
                        id == request_id
                            && *workspace == root
                            && reply["workspace"] == *workspace
                            && reply["operation"] == *op
                    });
                    pos.map(|i| pending.remove(i))
                };
                if matched.is_none() {
                    return Ok(None);
                }
                if let Some(error) = reply["error"].as_str() {
                    host::show_notification(
                        NotificationLevel::Warning,
                        "Spring Boot Dashboard",
                        error,
                    );
                    return Ok(None);
                }
                match reply["operation"].as_str() {
                    Some("list-targets") => host::publish_tree(
                        "apps",
                        "Spring Boot Dashboard",
                        &serde_json::to_string(&app_nodes(&reply["data"])?)
                            .map_err(|e| e.to_string())?,
                    )?,
                    Some("inspect") => host::publish_tree(
                        "live",
                        "Spring Live Data",
                        &serde_json::to_string(&live_nodes(&reply["data"]))
                            .map_err(|e| e.to_string())?,
                    )?,
                    _ => request("list-targets", "{}")?,
                }
                return Ok(None);
            }
            let operation = match id.as_str() {
                "refresh" => "list-targets",
                "run" => "start",
                "profile" => "profiles",
                "debug" => "debug",
                "stop" => "stop",
                "console" => "console",
                "open" => "open",
                "inspect" => "inspect",
                _ => return Err("unknown dashboard command".into()),
            };
            request(operation, arg.as_deref().unwrap_or("{}"))?;
            Ok(None)
        }
    }
    export!(Dashboard);
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    #[test]
    fn workspace_keys_match_ipc_paths_without_changing_posix_names() {
        assert_eq!(workspace_key(r"\\?\C:\work\api"), "C:/work/api");
        assert_eq!(workspace_key(r"\\?\UNC\server\share\app"), "//server/share/app");
        assert_eq!(workspace_key(r"/work/a\b"), r"/work/a\b");
    }

    #[test]
    fn app_nodes_keep_distinct_target_ids_and_scope_actions() {
        let nodes = app_nodes(&json!([
            {"id":"boot:api","name":"API","module":"/p/api","state":"running","sessionId":"run1"},
            {"id":"boot:worker","name":"Worker","module":"/p/worker","state":"stopped","sessionId":null}
        ])).unwrap();
        assert_ne!(nodes[1]["id"], nodes[2]["id"]);
        let actions = nodes[1]["actions"].as_array().unwrap();
        assert!(
            actions
                .iter()
                .any(|a| a["command"] == "stop" && a["arg"].as_str().unwrap().contains("run1"))
        );
        assert!(
            !nodes[2]["actions"]
                .as_array()
                .unwrap()
                .iter()
                .any(|a| a["command"] == "stop")
        );
    }

    #[test]
    fn live_data_preserves_the_bean_mapping_property_and_memory_values() {
        let data = json!({"beans":{"contexts":{"app":{"beans":{"service":{"type":"demo.Service"}}}}},"mappings":{"GET /api":"demo.Controller"},"env":{"activeProfiles":["dev"]},"memory":{"used":{"measurements":[{"value":1234}]}}});
        let nodes = live_nodes(&data);
        let text = serde_json::to_string(&nodes).unwrap();
        for expected in [
            "Beans",
            "Endpoints",
            "Properties",
            "Memory",
            "demo.Service",
            "GET /api",
            "1234",
        ] {
            assert!(text.contains(expected), "missing {expected}");
        }
    }

    #[test]
    fn missing_and_oversized_targets_fail_explicitly() {
        assert!(app_nodes(&json!({})).is_err());
        let apps = vec![json!({"id":"x","name":"X"}); 1001];
        assert!(app_nodes(&json!(apps)).is_err());
    }
}
