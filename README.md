## Verify the Deployment

After completing the setup, verify that the application is running correctly.

### 1. Run the Setup Script

From the repository root:

```bash
./setup.sh
```

The script creates/reuses the `demo` kind cluster, installs `ingress-nginx`, builds and loads the Docker image, and deploys the Helm chart.

### 2. Verify Kubernetes Resources

Check the application pods:

```bash
kubectl get pods -n demo
```

Expected result:

```
NAME                    READY   STATUS    RESTARTS
demo-xxxxxxxxxx         1/1     Running   0
demo-xxxxxxxxxx         1/1     Running   0
```

Check the Service:

```bash
kubectl get svc -n demo
```

Check the Ingress:

```bash
kubectl get ingress -n demo
```

The Ingress should show:

```
HOST
demo.local
```

### 3. Configure the Local Hostname

Verify that `demo.local` is mapped to localhost:

```bash
grep demo.local /etc/hosts
```

If it is not present, add it:

```bash
echo "127.0.0.1 demo.local" | sudo tee -a /etc/hosts
```

### 4. Test the Application

Test the main application endpoint:

```bash
curl http://demo.local/
```

Expected response:

```json
{
  "app": "demo-app",
  "version": "1.0.0",
  "pod": "<pod-hostname>"
}
```

The `pod` value will be different for each running pod.

### 5. Test the Health Endpoint

Run:

```bash
curl -i http://demo.local/healthz
```

Expected result:

```
HTTP/1.1 200 OK
```

This confirms that the application is healthy and reachable through the Ingress.

### 6. Verify ConfigMap Values

Check that `APP_NAME` and `VERSION` are supplied to the application through the ConfigMap:

```bash
kubectl exec -n demo deployment/demo -- env | grep -E 'APP_NAME|VERSION'
```

Expected:

```
APP_NAME=demo-app
VERSION=1.0.0
```

### 7. Verify the Helm Release

Check the Helm release:

```bash
helm list -n demo
```

Expected release:

```
demo
```

### 8. Verify All Application Resources

Run:

```bash
kubectl get all -n demo
```

The output should show:

- Deployment
- ReplicaSet
- 2 running Pods
- Service

### 9. Verify Helm Value Overrides

The chart supports runtime value overrides. Test the rendered chart with:

```bash
helm template demo ./chart \
  --set replicaCount=3 \
  --set config.appName=test-app \
  --set config.version=2.0.0
```

Verify that the rendered output contains:

```
replicas: 3
```

and:

```
APP_NAME: test-app
VERSION: 2.0.0
```


### ---------------------------------

# Enterprise Bot Task

Parts 1 to 5: a small HTTP service and non-root Docker image, a Helm chart, a local kind deployment, a debug lab (`lab/FINDINGS.md`), and a written answer (`ANSWERS.md`).

## Resource requests and limits

| | CPU | Memory |
|---|---|---|
| requests | `100m` | `128Mi` |
| limits | `250m` | `256Mi` |

These are estimates for a small, mostly idle Node.js service. I did not load-test them.

- **Memory 128Mi request, 256Mi limit.** An idle Node process sits well below the request, and the limit (2x) leaves room for spikes while still stopping a runaway process.
- **CPU 100m request, 250m limit.** The service does almost no work between requests, so a small guaranteed share is enough to schedule two replicas. The risk of the limit is throttling under load, which shows up as latency, not errors.

In the debug lab, the metrics workload asked for a `2` CPU request and `4` CPU limit. The LimitRange caps CPU at `1` per container, so I set it to `50m`/`64Mi` requests and `200m`/`128Mi` limits, matching the other lab workloads.

## What I skipped, and the risk

- **Load testing.** The numbers above may waste capacity or cause throttling and OOM kills.
- **Tests, CI, image scanning, digest pinning.** Regressions and CVEs are only caught by hand.
- **TLS and NetworkPolicies.** Traffic is plain HTTP and any pod can reach the service.
- **Hardened `securityContext` in the app chart.** The image runs as non-root, but the chart does not enforce it.
- **HPA and PodDisruptionBudget.** No scaling for spikes, and a node drain could take both replicas down.
- **Two lab defects.** The reporter's JSON-parse failure and the in-cluster `verify` checks are unfinished (`lab/FINDINGS.md`).
- **Tightening the lab's migrate Job.** I set `runAsNonRoot: false` and `readOnlyRootFilesystem: false` on it. The better fix is `runAsNonRoot: true` with `runAsUser: 65532`.
- **Rendering the chart where I wrote it.** Run `helm lint ./chart` and `helm template` before relying on it.

## What I would change for production

- Build, scan, and push the image in CI, pin it by digest, and deploy through a pipeline or GitOps.
- Measure real usage and set requests and limits from it.
- Run 3+ replicas with topology spread, a PodDisruptionBudget, an HPA, and a `startupProbe`.
- Enforce `runAsNonRoot`, a read-only root filesystem, dropped capabilities, NetworkPolicies, and least-privilege RBAC in the chart.
- Terminate TLS with cert-manager and move off the end-of-life `ingress-nginx` to the Gateway API, using the staged migration in `ANSWERS.md`.
- Add logs, metrics, alerts, and secret management.

## How I used AI

I used Claude (Anthropic) in a chat session. [Edit this to match the assessment's AI policy and what you did yourself.]

- **What it did.** It drafted the service, Dockerfile, chart, `ANSWERS.md`, `FINDINGS.md`, and this README. It also explained errors I pasted and suggested diagnostic commands for the lab.
- **What it could not do.** It had no access to my cluster and never ran `kubectl`, `helm`, `kind`, or Docker. I ran every command myself and pasted the real output back, and `FINDINGS.md` is based on that output.
- **Where I differed.** I first applied `runAsNonRoot: false` on the migrate Job instead of its suggested numeric `runAsUser`, which is why that item is listed above. Some early suggestions were wrong and needed correcting from real output, for example a probe moved to the app's default port that made the pod `Ready` while the Service still pointed at a closed port.

I reviewed what I committed, and anything I could not verify is listed above as skipped or unfinished.
