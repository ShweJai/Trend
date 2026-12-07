// Trend: build -> test -> push to Docker Hub -> deploy to EKS
// Docker Hub: the jenkins user on the server is logged in (`docker login`),
// so no password is stored in Jenkins or in this repo.
pipeline {
  agent any

  options {
    disableConcurrentBuilds()
    buildDiscarder(logRotator(numToKeepStr: '20'))
  }

  environment {
    AWS_REGION   = 'us-east-1'
    CLUSTER_NAME = 'devops-eks'
    DOCKERHUB_USR = 'nithishraja1611'
    TAG          = "${env.BUILD_NUMBER}"
  }

  stages {
    stage('Build image') {
      steps {
        sh 'docker build -t "$DOCKERHUB_USR/trend:$TAG" -t "$DOCKERHUB_USR/trend:latest" .'
      }
    }

    stage('Smoke test') {
      steps {
        sh '''
          docker rm -f trend-test >/dev/null 2>&1 || true
          docker run -d --name trend-test -p 13000:3000 "$DOCKERHUB_USR/trend:$TAG"
          for i in $(seq 1 15); do
            curl -fsS http://localhost:13000/healthz && break
            sleep 2
          done
          curl -fsS http://localhost:13000/ | grep -q "<title>"
        '''
      }
      post {
        always { sh 'docker rm -f trend-test >/dev/null 2>&1 || true' }
      }
    }

    stage('Push to Docker Hub') {
      steps {
        sh '''
          docker push "$DOCKERHUB_USR/trend:$TAG"
          docker push "$DOCKERHUB_USR/trend:latest"
        '''
      }
    }

    stage('Deploy to EKS') {
      steps {
        sh '''
          aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME"
          kubectl apply -f k8s/namespace.yaml
          sed "s|IMAGE_PLACEHOLDER|$DOCKERHUB_USR/trend:$TAG|" k8s/deployment.yaml | kubectl apply -f -
          kubectl apply -f k8s/service.yaml
          kubectl -n trend rollout status deployment/trend --timeout=180s
          kubectl -n trend get pods,svc -o wide
        '''
      }
    }
  }

  post {
    always {
      sh 'docker image prune -f || true'
    }
  }
}
