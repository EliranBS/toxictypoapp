pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }

    environment {
        APP_NAME = 'toxictypoapp'
        APP_PORT = '8080'
        DOCKER_NETWORK = "toxictypoapp-${env.BUILD_NUMBER}"
        APP_CONTAINER = "toxictypoapp-app-${env.BUILD_NUMBER}"
        PYTHON_E2E_IMAGE = 'python:2.7-slim'
    }

    stages {
        stage('Branch Gate') {
            steps {
                script {
                    boolean supportedBranch = (env.BRANCH_NAME == 'master') || (env.BRANCH_NAME ==~ /^feature\/.+/)
                    if (!supportedBranch) {
                        currentBuild.result = 'NOT_BUILT'
                        error("Unsupported GitHub branch '${env.BRANCH_NAME}'. This pipeline runs for master and feature/* branches.")
                    }
                    env.SAFE_BRANCH_NAME = env.BRANCH_NAME.replaceAll('[^A-Za-z0-9_.-]', '-')
                    env.DOCKER_IMAGE = "${env.APP_NAME}:${env.SAFE_BRANCH_NAME}-${env.BUILD_NUMBER}"
                    echo "Running GitHub Multibranch Pipeline for branch '${env.BRANCH_NAME}' with Docker image '${env.DOCKER_IMAGE}'."
                }
            }
        }

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build with Maven') {
            steps {
                sh 'chmod +x ./mvnw'
                sh './mvnw -B -DskipTests package'
            }
            post {
                failure {
                    echo 'Maven build failed. Review compilation errors above.'
                }
            }
        }

        stage('Run Maven Tests') {
            steps {
                sh './mvnw -B test'
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'target/surefire-reports/*.xml'
                }
                failure {
                    echo 'Maven tests failed. Review unit test output and surefire reports above.'
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                sh 'docker build --pull -t "$DOCKER_IMAGE" .'
            }
            post {
                failure {
                    echo 'Docker image build failed. Confirm Docker is available on the Jenkins agent and the Dockerfile builds successfully.'
                }
            }
        }

        stage('Run Application Container') {
            steps {
                sh '''
                    set -eu
                    docker network create "$DOCKER_NETWORK"
                    docker run -d --rm \
                        --name "$APP_CONTAINER" \
                        --network "$DOCKER_NETWORK" \
                        -p "$APP_PORT:$APP_PORT" \
                        "$DOCKER_IMAGE"
                '''
                sh '''
                    set -eu
                    docker run --rm \
                        --network "$DOCKER_NETWORK" \
                        -e APP_CONTAINER="$APP_CONTAINER" \
                        -e APP_PORT="$APP_PORT" \
                        "$PYTHON_E2E_IMAGE" \
                        python - <<'PY'
import os
import sys
import time
try:
    import urllib2
except ImportError:
    import urllib.request as urllib2

url = 'http://%s:%s/' % (os.environ['APP_CONTAINER'], os.environ['APP_PORT'])
deadline = time.time() + 60
last_error = None
while time.time() < deadline:
    try:
        urllib2.urlopen(url, timeout=2).read()
        print('Application is ready at %s' % url)
        sys.exit(0)
    except Exception as exc:
        last_error = exc
        time.sleep(2)
print('Application did not become ready at %s. Last error: %s' % (url, last_error))
sys.exit(1)
PY
                '''
            }
            post {
                failure {
                    echo 'Application container failed to start or did not become ready on port 8080.'
                    sh 'docker logs "$APP_CONTAINER" || true'
                }
            }
        }

        stage('Run E2E Tests') {
            parallel {
                stage('E2E Batch 1') {
                    steps {
                        sh '''
                            set -eu
                            docker run --rm \
                                --network "$DOCKER_NETWORK" \
                                -v "$WORKSPACE/src/test:/tests:ro" \
                                -w /tests \
                                -e SERVER="$APP_CONTAINER:$APP_PORT" \
                                "$PYTHON_E2E_IMAGE" \
                                sh -c 'pip install --no-cache-dir -r requirments.txt && python e2e_test.py "$SERVER" e2e 0'
                        '''
                    }
                }
                /*
                 * Additional E2E batches can be added here when src/test/e2e is split
                 * into deterministic shard files such as e2e-batch-1, e2e-batch-2, and
                 * e2e-batch-3. Keep the same docker run command and pass the shard file
                 * name as the second e2e_test.py argument to run batches in parallel.
                 */
            }
            post {
                failure {
                    echo 'E2E tests failed. Review the Python 2.7 test output and application container logs above.'
                    sh 'docker logs "$APP_CONTAINER" || true'
                }
            }
        }

        stage('Deploy Placeholder to AWS') {
            when {
                branch 'master'
            }
            steps {
                echo 'Master branch passed all checks.'
                echo 'Placeholder only: replace this stage with safe AWS deployment commands, such as pushing the image to ECR and updating ECS, EKS, or Elastic Beanstalk.'
                echo 'No AWS resources are modified by this placeholder stage.'
            }
        }
    }

    post {
        always {
            sh '''
                docker rm -f "$APP_CONTAINER" >/dev/null 2>&1 || true
                docker network rm "$DOCKER_NETWORK" >/dev/null 2>&1 || true
            '''
        }
        failure {
            echo "Pipeline failed for GitHub branch '${env.BRANCH_NAME}'. Check the failed stage logs for details."
        }
        success {
            echo "Pipeline completed successfully for GitHub branch '${env.BRANCH_NAME}'."
        }
    }
}
