
# Findings — Part 4 debug lab

Fill in one entry per defect you find. Paste the *actual* output you saw —
we cross-check it against your session recording and your git diff, and the
diagnostic path matters more to us than the fix itself.

Before you start investigating, begin recording:
`script -q part4-session.log` (or `asciinema rec part4-session.cast`), and
commit that file alongside this one.

---

## Defect 1

**Symptom** (what you observed — paste the real command output):
 ./scenario.sh up
==> applying cluster environment (cluster-state/)
error validating "cluster-state/limits.yaml": error validating data: failed to download openapi: Get "http://localhost:8080/openapi/v2?timeout=32s": dial tcp 127.0.0.1:8080: connect: connection refused; if you choose to ignore these errors, turn validation off with --validate=false
error validating "cluster-state/namespace.yaml": error validating data: failed to download openapi: Get "http://localhost:8080/openapi/v2?timeout=32s": dial tcp 127.0.0.1:8080: connect: connection refused; if you choose to ignore these errors, turn validation off with --validate=false
==> installing the broken chart
Error: kubernetes cluster unreachable: Get "http://localhost:8080/version": dial tcp 127.0.0.1:8080: connect: connection refused

helm reported an error. That is not your machine misbehaving —
it is part of the exercise. Read the error; it is evidence.

Lab is (partially) installed. Investigate with kubectl, fix the chart,
re-run './scenario.sh up' to apply your fixes, and './scenario.sh verify'
to check progress.

**Cause** (the actual root cause, not the symptom restated):
The Kind was not running and the namespace.yaml was failing

**Fix** (what you changed, and why this over alternatives):
Created a new cluster "demo" and the namespace was created

**How I found it** (the sequence of commands/reasoning that led you here):
By running the ./scenario.sh up  -- Reading the error output (error validating "cluster-state/namespace.yaml)
---

## Defect 2

**Symptom:**
 ./scenario.sh up
==> applying cluster environment (cluster-state/)
limitrange/debug-lab-guardrails created
namespace/debug-lab unchanged
==> installing the broken chart
level=WARN msg="upgrade failed" name=debug-lab error="failed to create resource: server-side apply failed for object debug-lab/migrate batch/v1, Kind=Job: Job.batch \"migrate\" is invalid: spec.template.spec.restartPolicy: Required value: valid values: \"OnFailure\", \"Never\""
Error: UPGRADE FAILED: failed to create resource: server-side apply failed for object debug-lab/migrate batch/v1, Kind=Job: Job.batch "migrate" is invalid: spec.template.spec.restartPolicy: Required value: valid values: "OnFailure", "Never"

helm reported an error. That is not your machine misbehaving —
it is part of the exercise. Read the error; it is evidence.

Lab is (partially) installed. Investigate with kubectl, fix the chart,
re-run './scenario.sh up' to apply your fixes, and './scenario.sh verify'
to check progress.


**Cause:**
invalid: spec.template.spec.restartPolicy: Required value: valid values: \"OnFailure\", \"Never\""
Reason -- Jobs only accept OnFailure or Never

**Fix:**
Change made in migrate-job.yaml -- "Always" to "OnFailure"

**How I found it:**
Reading the error output -- invalid: spec.template.spec.restartPolicy: Required value: valid values

---

## Defect 3

**Symptom:**
root@ip-172-31-38-4:/home/ubuntu/enterprise-bot-task-repo/lab# kubectl describe pod -l job-name=migrate | tail -20
  Ready                       False
  ContainersReady             False
  PodScheduled                True
Volumes:
  kube-api-access-mcx56:
    Type:                    Projected (a volume that contains injected data from multiple sources)
    TokenExpirationSeconds:  3607
    ConfigMapName:           kube-root-ca.crt
    Optional:                false
    DownwardAPI:             true
QoS Class:                   Burstable
Node-Selectors:              <none>
Tolerations:                 node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                             node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:
  Type     Reason     Age                     From               Message
  ----     ------     ----                    ----               -------
  Normal   Scheduled  8m50s                   default-scheduler  Successfully assigned debug-lab/migrate-cx6zz to demo-control-plane
  Normal   Pulled     3m31s (x26 over 8m49s)  kubelet            spec.containers{migrate}: Container image "docker.io/ebinterview/eb-debug-app:1.0.1" already present on machine and can be accessed by the pod
  Warning  Failed     3m31s (x26 over 8m49s)  kubelet            spec.containers{migrate}: Error: container has runAsNonRoot and image has non-numeric user (nonroot), cannot verify user is non-root (pod: "migrate-cx6zz_debug-lab(e031377e-7fcf-461c-b382-b7f82c48450a)", container: migrate)

root@ip-172-31-38-4:/home/ubuntu/enterprise-bot-task-repo/lab# docker exec demo-control-plane crictl inspecti docker.io/ebinterview/eb-debug-app:1.0.1 | grep -iE '"(uid|username|user)"'
        "User": "nonroot",
    "username": "nonroot"

**Cause:**
runAsNonRoot: true

**Fix:**
runAsNonRoot: true
runAsUser: 65532

**How I found it:**
kubectl describe pod -l job-name=migrate
Error: container has runAsNonRoot and image has non-numeric user

---

## Defect 4

**Symptom:**

kubectl logs backend-88d6d67b6-bj8hf
2026/12/05 07:07:17 eb-debug-app 2.0.0 starting: mode=api pod=backend-88d6d67b6-bj8hf listening on :8080 (image default is 8081; set PORT to override)

**Cause:**
The default port was 8081

**Fix:**
- name: PORT
value: {{ .Values.common.port | quote }}

**How I found it:**
By check in the pod logs

---

## Defect 5

**Symptom:**
worker could not initialise its cache: mkdir /var/cache/app: read-only file system — the process needs a writable directory at /var/cache/app (mount a volume there, or set CACHE_DIR)

**Cause:**
mkdir /var/cache/app was not mounted

**Fix:**
Added the volume in worker.yaml

           volumeMounts:
            - name: cache
              mountPath: /var/cache/app
      volumes:
        - name: cache
          emptyDir:
            sizeLimit: 64Mi

**How I found it:**
 kubectl logs worker-85c774d568-qlp7x
2026/12/05 07:43:09 FATAL: worker could not initialise its cache: mkdir /var/cache/app: read-only file system — the process needs a writable directory at /var/cache/app (mount a volume there, or set CACHE_DIR)

---


## Defect 6

**Symptom:**
Error creating: pods "metrics-547dccf75-ml9cr" is forbidden: maximum cpu usage per Container is 1, but limit is 4

**Cause:**
 maximum cpu usage per Container is 1, but limit is 4

**Fix:**
Changed the resources

metrics:
  resources:
    requests:
      cpu: "50m"
      memory: "64Mi"
    limits:
      cpu: "200m"
      memory: "128Mi

**How I found it:**
Error creating: pods "metrics-547dccf75-ml9cr" is forbidden: maximum cpu usage per Container is 1, but limit is 4



## Defect 7

**Symptom:**
kubectl logs deploy/gateway | tail -15
2026/12/05 08:28:46 GET /healthz -> 503 (from 10.244.0.1:58282)
2026/12/05 08:28:48 readiness failed: backend not reachable: GET http://backend.default.svc:8080/healthz: Get "http://backend.default.svc:8080/healthz": dial tcp: lookup backend.default.svc on 10.96.0.10:53: no such host
2026/12/05 08:28:48 GET /healthz -> 503 (from 10.244.0.1:58286)
2026/12/05 08:28:53 readiness failed: backend not reachable: GET http://backend.default.svc:8080/healthz: Get "http://backend.default.svc:8080/healthz": dial tcp: lookup backend.default.svc on 10.96.0.10:53: no such host
2026/12/05 08:28:53 GET /healthz -> 503 (from 10.244.0.1:57266)

**Cause:**
The gateway is deliberately returning 503 from its readiness check because it can't resolve its backend

backend.default.svc

**Fix:**
BACKEND_URL: "http://backend:8080" 

**How I found it:**


## Defect 8

**Symptom:**
kubectl logs deploy/reporter | tail -15
2026/12/05 08:23:30 pod list failed: kubernetes API returned HTTP 403: {"kind":"Status","apiVersion":"v1","metadata":{},"status":"Failure","message":"pods is forbidden: User \"system:serviceaccount:debug-lab:reporter\" cannot list resource \"pods\" in API group \"\" in the namespace \"debug-lab\"","reason":"Forbidden","details":{"kind":"pods"},"code":403}
2026/12/05 08:23:30 GET /healthz -> 503 (from 10.244.0.1:34140)
2026/12/05 08:23:35 GET /healthz -> 503 (from 10.244.0.1:34154)
2026/12/05 08:23:40 pod list failed: kubernetes API returned HTTP 403:

**Cause:**
kubernetes API returned HTTP 403
backend.default.svc

cannot list resource  -- role issue

**Fix:**

subjects:
  - kind: ServiceAccount
    name: reporter
    namespace: {{ .Release.Namespace }}

**How I found it:**
checking the pod logs
 

=====
If you ran out of time on any defect, say so here and describe what you would
have tried next — that section is read carefully and counts in your favour.

I did not finish two things: the reporter's parse pod list: unexpected end of JSON input, and the three in-cluster verify checks. ./scenario.sh verify ends at 7 passing and 4 failing.

Reporter. I ruled out RBAC and the API. The API returns a valid 43,182-byte pod list for the reporter's ServiceAccount, so the problem is in what the app does with the response. The only structural difference from the working worker is a read-only root filesystem with no writable volume. My leading hypothesis is that the app writes the response to a scratch path, fails silently, and reads back an empty file. Next I would:

Mount an emptyDir at /tmp, keeping readOnlyRootFilesystem: true.
If that fails, temporarily turn the flag off as an experiment, use a debug container to find which directory the app writes to, then restore the flag and mount that directory.
Replay the API call from inside the cluster with the reporter's own token.
If the filesystem is not the cause, check memory limits and OOMKilled, and any app option that limits what it fetches.

----
In-cluster verify checks. The backend, gateway /status, and reporter /report checks all run from one throwaway pod, so they fail together if that pod has a problem. The backend itself is healthy, since the gateway reaches it through the Service and gets 200. What I could not explain is why gateway /status doesn't report backend=ok while the gateway is 1/1. Next I would:

Run the script's probe by hand without 2>/dev/null.
Port-forward the gateway and read its /status body directly.
Check the gateway Service's 80 -> 8080 mapping and its endpoints.
Compare nslookup for the short and fully qualified names.
Re-run verify once the reporter is fixed.
