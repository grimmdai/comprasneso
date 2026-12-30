import json
import os
import sys
from datetime import datetime, timezone
from typing import Any, Dict, List, Set

import requests
from google.auth.transport.requests import Request
from google.oauth2 import service_account

FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging"
FIRESTORE_SCOPE = "https://www.googleapis.com/auth/datastore"


def load_service_account() -> Dict[str, Any]:
    raw = os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON", "").strip()
    if not raw:
        raise RuntimeError("Falta FIREBASE_SERVICE_ACCOUNT_JSON en el entorno")
    return json.loads(raw)


def get_access_token(sa_info: Dict[str, Any], scopes: List[str]) -> str:
    creds = service_account.Credentials.from_service_account_info(
        sa_info, scopes=scopes
    )
    creds.refresh(Request())
    return creds.token


def firestore_base_url(project_id: str) -> str:
    return (
        f"https://firestore.googleapis.com/v1/projects/{project_id}"
        "/databases/(default)/documents"
    )


def parse_fs_value(val: Dict[str, Any]) -> Any:
    if "stringValue" in val:
        return val["stringValue"]
    if "booleanValue" in val:
        return val["booleanValue"]
    if "integerValue" in val:
        return int(val["integerValue"])
    if "doubleValue" in val:
        return float(val["doubleValue"])
    if "arrayValue" in val:
        values = val["arrayValue"].get("values", [])
        return [parse_fs_value(v) for v in values]
    if "mapValue" in val:
        fields = val["mapValue"].get("fields", {})
        return {k: parse_fs_value(v) for k, v in fields.items()}
    return None


def parse_fs_doc(doc: Dict[str, Any]) -> Dict[str, Any]:
    name = doc.get("name", "")
    doc_id = name.split("/")[-1] if name else ""
    fields = doc.get("fields", {})
    out = {k: parse_fs_value(v) for k, v in fields.items()}
    out["_id"] = doc_id
    out["_name"] = name
    return out


def list_collection_docs(
    base_url: str, headers: Dict[str, str], collection_path: str, page_size: int = 200
) -> List[Dict[str, Any]]:
    url = f"{base_url}/{collection_path}?pageSize={page_size}"
    docs: List[Dict[str, Any]] = []
    while url:
        resp = requests.get(url, headers=headers, timeout=25)
        if resp.status_code == 404:
            return []
        resp.raise_for_status()
        payload = resp.json()
        for raw_doc in payload.get("documents", []):
            docs.append(parse_fs_doc(raw_doc))
        next_token = payload.get("nextPageToken")
        url = (
            f"{base_url}/{collection_path}?pageSize={page_size}&pageToken={next_token}"
            if next_token
            else ""
        )
    return docs


def patch_doc_fields(
    doc_name: str, headers: Dict[str, str], fields_payload: Dict[str, Any]
) -> None:
    mask_paths = "&".join(f"updateMask.fieldPaths={k}" for k in fields_payload.keys())
    url = f"https://firestore.googleapis.com/v1/{doc_name}?{mask_paths}"
    resp = requests.patch(
        url, headers=headers, json={"fields": fields_payload}, timeout=20
    )
    resp.raise_for_status()


def send_fcm_token(
    access_token: str,
    project_id: str,
    token: str,
    title: str,
    body: str,
    data: Dict[str, str],
) -> bool:
    url = f"https://fcm.googleapis.com/v1/projects/{project_id}/messages:send"
    headers = {
        "Authorization": f"Bearer {access_token}",
        "Content-Type": "application/json; charset=UTF-8",
    }
    payload = {
        "message": {
            "token": token,
            "notification": {"title": title, "body": body},
            "data": data,
            "android": {
                "priority": "high",
                "notification": {
                    "channel_id": "neso_notifications",
                    "sound": "default",
                },
            },
        }
    }
    resp = requests.post(url, headers=headers, json=payload, timeout=20)
    if resp.status_code == 200:
        return True
    print(f"[FCM] Error token {token[:14]}...: {resp.status_code} {resp.text}")
    return False


def send_fcm_topic(
    access_token: str,
    project_id: str,
    topic: str,
    title: str,
    body: str,
    data: Dict[str, str],
) -> bool:
    url = f"https://fcm.googleapis.com/v1/projects/{project_id}/messages:send"
    headers = {
        "Authorization": f"Bearer {access_token}",
        "Content-Type": "application/json; charset=UTF-8",
    }
    payload = {
        "message": {
            "topic": topic,
            "notification": {"title": title, "body": body},
            "data": data,
            "android": {
                "priority": "high",
                "notification": {
                    "channel_id": "neso_notifications",
                    "sound": "default",
                },
            },
        }
    }
    resp = requests.post(url, headers=headers, json=payload, timeout=20)
    if resp.status_code == 200:
        return True
    print(f"[FCM] Error topic {topic}: {resp.status_code} {resp.text}")
    return False


def collect_user_tokens(user_doc: Dict[str, Any]) -> List[str]:
    tokens: Set[str] = set()
    single = str(user_doc.get("fcmToken") or "").strip()
    if single:
        tokens.add(single)
    arr = user_doc.get("fcmTokens")
    if isinstance(arr, list):
        for t in arr:
            s = str(t or "").strip()
            if s:
                tokens.add(s)
    return list(tokens)


def process_user_notifications(
    base_url: str,
    fs_headers: Dict[str, str],
    fcm_token: str,
    project_id: str,
) -> int:
    users = list_collection_docs(base_url, fs_headers, "users", page_size=200)
    sent_count = 0

    for user_doc in users:
        uid = str(user_doc.get("_id") or "").strip()
        if not uid:
            continue
        tokens = collect_user_tokens(user_doc)
        if not tokens:
            continue

        notifs = list_collection_docs(
            base_url, fs_headers, f"users/{uid}/notifications", page_size=100
        )
        for notif in notifs:
            if notif.get("pushSent") is True:
                continue
            doc_name = notif.get("_name", "")
            if not doc_name:
                continue

            title = str(notif.get("title") or "Compras NESO")
            body = str(notif.get("body") or "")
            data = {
                "type": str(notif.get("type") or "system"),
                "status": str(notif.get("status") or ""),
                "notifId": str(notif.get("_id") or ""),
            }

            ok_any = False
            for tok in tokens:
                if send_fcm_token(fcm_token, project_id, tok, title, body, data):
                    ok_any = True

            now_iso = datetime.now(timezone.utc).isoformat()
            patch_doc_fields(
                doc_name,
                fs_headers,
                {
                    "pushSent": {"booleanValue": True},
                    "pushDelivered": {"booleanValue": ok_any},
                    "pushSentAt": {"timestampValue": now_iso},
                },
            )
            if ok_any:
                sent_count += 1
    return sent_count


def process_broadcasts(
    base_url: str,
    fs_headers: Dict[str, str],
    fcm_token: str,
    project_id: str,
) -> int:
    docs = list_collection_docs(
        base_url, fs_headers, "broadcast_notifications", page_size=100
    )
    sent_count = 0
    users_cache: List[Dict[str, Any]] | None = None

    for bcast in docs:
        if bcast.get("sent") is True:
            continue
        doc_name = bcast.get("_name", "")
        if not doc_name:
            continue

        recipient = str(bcast.get("recipient") or "").strip()
        title = str(bcast.get("title") or "Compras NESO").strip()
        message = str(bcast.get("message") or "").strip()
        data = {"type": "broadcast", "recipient": recipient}

        ok_any = False
        if recipient.lower() in ("@todos", "todos", "all", "@all"):
            ok_any = send_fcm_topic(
                fcm_token, project_id, "neso_announcements", title, message, data
            )
        elif "@" in recipient:
            if users_cache is None:
                users_cache = list_collection_docs(
                    base_url, fs_headers, "users", page_size=200
                )
            target_email = recipient.lower()
            matched_users = [
                u
                for u in users_cache
                if str(u.get("email") or "").strip().lower() == target_email
            ]
            for u in matched_users:
                for tok in collect_user_tokens(u):
                    if send_fcm_token(
                        fcm_token, project_id, tok, title, message, data
                    ):
                        ok_any = True
        else:
            user_url = f"{base_url}/users/{recipient}"
            resp = requests.get(user_url, headers=fs_headers, timeout=15)
            if resp.status_code == 200:
                u = parse_fs_doc(resp.json())
                for tok in collect_user_tokens(u):
                    if send_fcm_token(
                        fcm_token, project_id, tok, title, message, data
                    ):
                        ok_any = True

        now_iso = datetime.now(timezone.utc).isoformat()
        patch_doc_fields(
            doc_name,
            fs_headers,
            {
                "sent": {"booleanValue": True},
                "delivered": {"booleanValue": ok_any},
                "sentAt": {"timestampValue": now_iso},
            },
        )
        if ok_any:
            sent_count += 1
    return sent_count


def main() -> int:
    sa_info = load_service_account()
    project_id = (
        os.environ.get("FIREBASE_PROJECT_ID")
        or sa_info.get("project_id")
        or "compras-neso-app"
    ).strip()

    fcm_token = get_access_token(sa_info, [FCM_SCOPE])
    fs_token = get_access_token(sa_info, [FIRESTORE_SCOPE])

    base_url = firestore_base_url(project_id)
    fs_headers = {
        "Authorization": f"Bearer {fs_token}",
        "Content-Type": "application/json",
    }

    user_sent = process_user_notifications(base_url, fs_headers, fcm_token, project_id)
    bcast_sent = process_broadcasts(base_url, fs_headers, fcm_token, project_id)
    print(f"[BOT] Enviadas: user_notifications={user_sent}, broadcasts={bcast_sent}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
anValue": True},
                "delivered": {"booleanValue": ok_any},
                "sentAt": {"timestampValue": now_iso},
            },
        )
        if ok_any:
            sent_count += 1
    return sent_count


def main() -> int:
    sa_info = load_service_account()
    project_id = (
        os.environ.get("FIREBASE_PROJECT_ID")
        or sa_info.get("project_id")
        or "compras-neso-app"
    ).strip()

    fcm_token = get_access_token(sa_info, [FCM_SCOPE])
    fs_token = get_access_token(sa_info, [FIRESTORE_SCOPE])

    base_url = firestore_base_url(project_id)
    fs_headers = {
        "Authorization": f"Bearer {fs_token}",
        "Content-Type": "application/json",
    }

    user_sent = process_user_notifications(base_url, fs_headers, fcm_token, project_id)
    bcast_sent = process_broadcasts(base_url, fs_headers, fcm_token, project_id)
    print(f"[BOT] Enviadas: user_notifications={user_sent}, broadcasts={bcast_sent}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
livered": {"booleanValue": ok_any},
                "sentAt": {"timestampValue": now_iso},
            },
        )
        if ok_any:
            sent_count += 1
    return sent_count


def main() -> int:
    sa_info = load_service_account()
    project_id = (
        os.environ.get("FIREBASE_PROJECT_ID")
        or sa_info.get("project_id")
        or "compras-neso-app"
    ).strip()

    fcm_token = get_access_token(sa_info, [FCM_SCOPE])
    fs_token = get_access_token(sa_info, [FIRESTORE_SCOPE])

    base_url = firestore_base_url(project_id)
    fs_headers = {
        "Authorization": f"Bearer {fs_token}",
        "Content-Type": "application/json",
    }

    user_sent = process_user_notifications(base_url, fs_headers, fcm_token, project_id)
    bcast_sent = process_broadcasts(base_url, fs_headers, fcm_token, project_id)
    print(f"[BOT] Enviadas: user_notifications={user_sent}, broadcasts={bcast_sent}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
