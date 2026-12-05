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

## How I Used AI

I used ChatGPT as a technical assistant during the assignment, mainly for:

- Clarifying Kubernetes, Helm, kind, and Docker concepts while implementing the solution.
- Reviewing my Helm templates and `setup.sh` for correctness and idempotency.
- Troubleshooting issues encountered while running the application locally, such as kind networking, Ingress configuration, and Kubernetes deployment errors.
- Helping interpret Kubernetes error messages and suggesting diagnostic commands.
- Reviewing the approach to the Part 4 debugging process and helping me understand the symptoms before making changes.

I executed the commands myself, verified the results on my local kind cluster, and made the final changes based on the observed behaviour. I did not use AI-generated or fabricated command output as evidence. For Part 4, the findings and session recording are based on my actual cluster and terminal session.

One example was the initial `ingress-nginx` setup: I encountered a connectivity issue when accessing `demo.local`. By investigating the kind container port mappings, I identified that ports 80/443 needed to be mapped to the kind control-plane node. I then incorporated the required configuration into the setup process.

I also used ChatGPT to help interpret the `runAsNonRoot` error in Part 4. I verified the suggested diagnosis against the actual Kubernetes events before modifying the chart.


