# toxictypoapp

`toxictypoapp` is a Java 8 Spring Boot web application built with Maven. The Spring Boot artifact is produced under the `target/` directory and the application listens on port `8080`.

## Local build

Make the Maven wrapper executable if needed, then run the repository build:

```bash
chmod +x ./mvnw
./mvnw verify
```

The runnable Spring Boot jar is created in `target/` after a successful build.

## Run locally with Maven

```bash
./mvnw spring-boot:run
```

Open the application in a browser at:

```text
http://localhost:8080/
```

## Build and run with Docker

Build the production Docker image:

```bash
docker build -t toxictypoapp:local .
```

Run the container on port `8080`:

```bash
docker run --rm --name toxictypoapp -p 8080:8080 toxictypoapp:local
```

Open the application in a browser at:

```text
http://localhost:8080/
```

### How the container starts

The [entrypoint](entrypoint.sh) uses `exec` to replace the shell with Java.
With the default [Dockerfile](Dockerfile) entrypoint, the JVM runs as PID 1
and receives container stop signals directly. Arguments after the image
name reach the application after `-jar /app/toxictypoapp.jar`. For example,
appending `--server.port=8081` changes the application port, so publish
`-p 8080:8081` to keep the same browser URL.

## Run E2E tests locally with Python 2.7 Docker

Start the app first, then run the E2E test script from a Python 2.7 container:

```bash
docker run --rm --network host \
  -v "$PWD/src/test:/tests:ro" \
  -w /tests \
  python:2.7-slim \
  sh -c 'pip install --no-cache-dir -r requirments.txt && python e2e_test.py localhost:8080 e2e 0'
```

> On Docker Desktop for macOS or Windows, `--network host` may not work the same way as on Linux. In that case, use `host.docker.internal:8080` instead of `localhost:8080`.

## Jenkins Multibranch Pipeline for GitHub

This repository includes a `Jenkinsfile` designed for a GitHub-hosted repository connected to a Jenkins Multibranch Pipeline job. Jenkins uses the standard `env.BRANCH_NAME` value provided by Multibranch Pipeline; no GitLab-specific branch variables or concepts are used.

### `feature/*` branches

For branches such as `feature/add-ci`, Jenkins runs the following stages:

1. Checkout from GitHub.
2. Build with Maven using `./mvnw -B -DskipTests package`.
3. Run Maven tests using `./mvnw -B test`.
4. Build the Docker image.
5. Run the application container locally on port `8080`.
6. Run E2E tests in a `python:2.7-slim` Docker container.
7. Stop and clean the application container and Docker network in `post` cleanup.

### `master` branch

The `master` branch runs everything from `feature/*` branches and then executes a safe AWS deployment placeholder stage. The placeholder intentionally does not modify AWS resources; replace it later with real deployment commands such as pushing to Amazon ECR and updating ECS, EKS, or Elastic Beanstalk.

### E2E parallelization plan

The current E2E input file is `src/test/e2e`, which is consumed as a single ordered list by `src/test/e2e_test.py`. The Jenkinsfile already uses a `parallel` block with one batch. To optimize E2E execution toward sub-10-second runs, split `src/test/e2e` into deterministic shard files such as `e2e-batch-1`, `e2e-batch-2`, and `e2e-batch-3`, then add matching parallel stages that pass each shard file as the second `e2e_test.py` argument.
