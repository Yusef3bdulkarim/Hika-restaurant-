# foundation-04-01 — Firebase project config + deny-all Rules

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The Firebase CLI did not know our two projects, and there were no Security Rules in the repo. Without Rules files under version control, whatever is in the console is the "truth" — untested and unreviewed.

## Assumptions
- `firebase init` not used (old templates, interactive) — files written by hand.
- `firebase.json` was rewritten as formatted JSON; the `flutter` section values are unchanged (only line breaks).
- `functions` entry points to `functions/`, which is created in 04-02 (emulators started with `--only firestore,storage` here).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `.firebaserc` default = **dev** | default = prod | A forgotten `--project` flag can never touch the real restaurant | Prod deploy must say `-P prod` explicitly |
| Deny-all Firestore + Storage Rules | Test-mode rules (`if true` until date) | Secure by default; each epic opens only its paths, with tests (architecture D1) | Nothing works from the app until opened — intended |
| `rules_version = '2'` | v1 | Required for recursive wildcards `{document=**}` in collection groups; current standard | — |
| Emulator ports = Firebase defaults (9099/8080/5001/9199) | Custom ports | Matches docs/tools; fewer surprises | Clash if another project's emulators run at the same time |
| `singleProjectMode: true` | Off | Emulator warns when the app uses another project id — catches dev/prod mix-ups | — |
| Functions `predeploy` runs lint + build | No predeploy | A broken or unlinted function can't be deployed | Slower deploy |

## Thinking steps
1. Name projects once (`.firebaserc`) so commands use aliases, not raw ids.
2. Start from "nothing allowed" — safest default.
3. Register rules, indexes, functions and emulators in `firebase.json`, keeping the FlutterFire section.
4. Start Firestore + Storage emulators (Java 25) → rules load, script runs, clean shutdown.

## Files
- `.firebaserc` — project aliases.
- `firebase.json` — rules, indexes, functions source, emulator ports (+ existing FlutterFire section).
- `firestore.rules` / `storage.rules` — deny-all.
- `firestore.indexes.json` — empty, filled when queries need composite indexes.

## Principles & patterns
- **Secure by default / least privilege** — open paths one by one — overkill for a throwaway prototype with no real users.
- **Infrastructure as code** — Rules live in git, reviewed and tested like app code.

## Tests
- No automated tests in this task — deny-all tests come in 04-03. Verified by `firebase emulators:exec --only firestore,storage` (rules loaded, exit 0).
- Known noise: Java 25 prints a `sun.misc.Unsafe` deprecation warning from the Storage rules runtime — harmless.

## Quiz
1. Why is the default alias `dev` and not `prod`?
2. What does `{document=**}` match, and why does it need `rules_version = '2'`?
3. Why are deny-all Rules safe even though the app already has Firebase config with API keys?
4. What would `singleProjectMode` catch?
5. What runs before a Functions deploy, and why?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 549a6b6 53f970a. -->

### 549a6b6 — chore(firebase): add project aliases, emulator config and deny-all rules

````diff
diff --git a/.firebaserc b/.firebaserc
new file mode 100644
index 0000000..36fb0de
--- /dev/null
+++ b/.firebaserc
@@ -0,0 +1,7 @@
+{
+  "projects": {
+    "default": "hika-dev-3fb2e",
+    "dev": "hika-dev-3fb2e",
+    "prod": "hika-279b8"
+  }
+}
diff --git a/firebase.json b/firebase.json
index 8abaa95..bd6d36f 100644
--- a/firebase.json
+++ b/firebase.json
@@ -1 +1,76 @@
-{"flutter":{"platforms":{"android":{"buildConfigurations":{"src\\dev":{"projectId":"hika-dev-3fb2e","appId":"1:168960226009:android:0df62f0054a1ce230704c8","fileOutput":"android/app/src/dev/google-services.json"},"src\\prod":{"projectId":"hika-279b8","appId":"1:425827701928:android:dab5d1eea1292d06d41e9d","fileOutput":"android/app/src/prod/google-services.json"}}},"dart":{"lib/core/firebase/firebase_options_dev.dart":{"projectId":"hika-dev-3fb2e","configurations":{"android":"1:168960226009:android:0df62f0054a1ce230704c8"}},"lib/core/firebase/firebase_options_prod.dart":{"projectId":"hika-279b8","configurations":{"android":"1:425827701928:android:dab5d1eea1292d06d41e9d"}}}}}}
\ No newline at end of file
+{
+  "flutter": {
+    "platforms": {
+      "android": {
+        "buildConfigurations": {
+          "src\\dev": {
+            "projectId": "hika-dev-3fb2e",
+            "appId": "1:168960226009:android:0df62f0054a1ce230704c8",
+            "fileOutput": "android/app/src/dev/google-services.json"
+          },
+          "src\\prod": {
+            "projectId": "hika-279b8",
+            "appId": "1:425827701928:android:dab5d1eea1292d06d41e9d",
+            "fileOutput": "android/app/src/prod/google-services.json"
+          }
+        }
+      },
+      "dart": {
+        "lib/core/firebase/firebase_options_dev.dart": {
+          "projectId": "hika-dev-3fb2e",
+          "configurations": {
+            "android": "1:168960226009:android:0df62f0054a1ce230704c8"
+          }
+        },
+        "lib/core/firebase/firebase_options_prod.dart": {
+          "projectId": "hika-279b8",
+          "configurations": {
+            "android": "1:425827701928:android:dab5d1eea1292d06d41e9d"
+          }
+        }
+      }
+    }
+  },
+  "firestore": {
+    "rules": "firestore.rules",
+    "indexes": "firestore.indexes.json"
+  },
+  "storage": {
+    "rules": "storage.rules"
+  },
+  "functions": [
+    {
+      "source": "functions",
+      "codebase": "default",
+      "ignore": [
+        "node_modules",
+        ".git",
+        "firebase-debug.log",
+        "firebase-debug.*.log",
+        "*.local"
+      ],
+      "predeploy": [
+        "npm --prefix \"$RESOURCE_DIR\" run lint",
+        "npm --prefix \"$RESOURCE_DIR\" run build"
+      ]
+    }
+  ],
+  "emulators": {
+    "auth": {
+      "port": 9099
+    },
+    "firestore": {
+      "port": 8080
+    },
+    "functions": {
+      "port": 5001
+    },
+    "storage": {
+      "port": 9199
+    },
+    "ui": {
+      "enabled": true
+    },
+    "singleProjectMode": true
+  }
+}
diff --git a/firestore.indexes.json b/firestore.indexes.json
new file mode 100644
index 0000000..415027e
--- /dev/null
+++ b/firestore.indexes.json
@@ -0,0 +1,4 @@
+{
+  "indexes": [],
+  "fieldOverrides": []
+}
diff --git a/firestore.rules b/firestore.rules
new file mode 100644
index 0000000..4291a68
--- /dev/null
+++ b/firestore.rules
@@ -0,0 +1,10 @@
+rules_version = '2';
+
+// Deny-all baseline. Each epic opens only the paths it needs, with Rules tests.
+service cloud.firestore {
+  match /databases/{database}/documents {
+    match /{document=**} {
+      allow read, write: if false;
+    }
+  }
+}
diff --git a/storage.rules b/storage.rules
new file mode 100644
index 0000000..e01802b
--- /dev/null
+++ b/storage.rules
@@ -0,0 +1,10 @@
+rules_version = '2';
+
+// Deny-all baseline. Receipt uploads are opened in E7 with Rules tests.
+service firebase.storage {
+  match /b/{bucket}/o {
+    match /{allPaths=**} {
+      allow read, write: if false;
+    }
+  }
+}
````

### 53f970a — fix(rules): address backend_scaffold review nits (only this task's files)

````diff
diff --git a/firebase.json b/firebase.json
index bd6d36f..177c8d2 100644
--- a/firebase.json
+++ b/firebase.json
@@ -45,9 +45,10 @@
       "ignore": [
         "node_modules",
         ".git",
-        "firebase-debug.log",
-        "firebase-debug.*.log",
-        "*.local"
+        "*-debug.log",
+        "*.local",
+        "test",
+        "scripts"
       ],
       "predeploy": [
         "npm --prefix \"$RESOURCE_DIR\" run lint",
````
