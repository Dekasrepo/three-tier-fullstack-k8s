# 🚀 Full-Stack User Management App on Kubernetes
A complete full-stack application demonstrating all major Kubernetes components, deployed with TLS/HTTPS support using mkcert.


## 📋 Table of Contents
- Overview
- Architecture
- Technologies Used
- Prerequisites
- Quick Start
- Detailed Setup
- Kubernetes Components
- TLS/HTTPS Setup
- Testing
- Troubleshooting
- Cleanup
  - Learning Resources
  - Contributing
  - Author
  - Acknowledgment


## 🎯 Overview
This project demonstrates how to deploy a full-stack application on Kubernetes with:

- Frontend: HTML/JavaScript user interface
- Backend: Node.js REST API
- Database: MongoDB with persistent storage
- Secure Access: local HTTPS with TLS certificates using mkcert
- All K8s Components: ConfigMap, Secret, PVC, Deployments, Services, Ingress

Local demo host: configure your own hostname and local TLS certificate before testing. The mkcert certificate is locally trusted only on devices where its CA is installed; it is not a publicly trusted production certificate.

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                         User Browser                         │
│                    https://your-local-hostname.test                     │
└──────────────────────────┬──────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                    Kubernetes Cluster                        │
│  ┌────────────────────────────────────────────────────────┐ │
│  │                 Ingress Controller                      │ │
│  │              (TLS Termination + Routing)                │ │
│  └─────────────┬──────────────────────┬───────────────────┘ │
│                │                      │                      │
│       /api/*   │                      │  /*                 │
│                ▼                      ▼                      │
│  ┌──────────────────────┐  ┌──────────────────────┐        │
│  │  Backend Service      │  │  Frontend Service     │        │
│  │  (ClusterIP:3000)     │  │  (ClusterIP:80)       │        │
│  └──────────┬────────────┘  └──────────┬───────────┘        │
│             │                           │                     │
│             ▼                           ▼                     │
│  ┌──────────────────────┐  ┌──────────────────────┐        │
│  │ Backend Pods (×2)     │  │ Frontend Pods (×2)    │        │
│  │ - Node.js API         │  │ - Nginx + HTML        │        │
│  │ - Port 3000           │  │ - Port 80             │        │
│  └──────────┬────────────┘  └───────────────────────┘        │
│             │                                                 │
│             │ reads config                                    │
│             ├──────────┐                                      │
│             │          │                                      │
│             ▼          ▼                                      │
│  ┌──────────────┐ ┌────────────┐                            │
│  │  ConfigMap    │ │  Secret    │                            │
│  │  - MAX_USERS  │ │  - API_KEY │                            │
│  │  - APP_NAME   │ │  - MONGO_URI │                            │
│  └───────────────┘ └────────────┘                            │
│             │                                                 │
│             │ connects to                                     │
│             ▼                                                 │
│  ┌──────────────────────┐                                    │
│  │  MongoDB Service      │                                    │
│  │  (ClusterIP:27017)    │                                    │
│  └──────────┬────────────┘                                    │
│             │                                                 │
│             ▼                                                 │
│  ┌──────────────────────┐                                    │
│  │  MongoDB Pod          │                                    │
│  │  - Port 27017         │                                    │
│  └──────────┬────────────┘                                    │
│             │                                                 │
│             ▼                                                 │
│  ┌──────────────────────┐                                    │
│  │  Persistent Volume    │                                    │
│  │  (1Gi Storage)        │                                    │
│  └───────────────────────┘                                    │
└─────────────────────────────────────────────────────────────┘

```

## 🛠️ Technologies Used
**Frontend**
- HTML5, CSS3, JavaScript
- Nginx (web server)

**Backend**
- Node.js 18
- Express.js
- Mongoose (MongoDB ODM)
- CORS

**Database**
- MongoDB 7.0

**Infrastructure***
- Kubernetes (Minikube for local development)
- Docker & Docker Compose
- mkcert (for local TLS certificates)

## 📦 Prerequisites
- Minikube (v1.30+)
- kubectl (v1.27+)
- Docker (v20.10+)
- Node.js (v18+) - for local testing
- mkcert - for TLS certificates
- Docker Hub account - for hosting images

***Install Prerequisites (Mac)***

**Install Minikube** 
```
brew install minikube
```

**Install kubectl**
```
brew install kubectl
```

**Install mkcert**
```
brew install mkcert
```

**Install mkcert CA**
```
mkcert -install
```

## 🚀 Quick Start

**1. Clone the repository**

```bash
git clone https://github.com/Dekasrepo/three-tier-fullstack-k8s.git
cd three-tier-fullstack-k8s
```

**2. Start Minikube and enable Ingress**

```bash
minikube start --cpus=4 --memory=4096
minikube addons enable ingress
```

**3. Build and push the Docker images**

Replace `njidekadocker` with your Docker Hub username.

```bash
cd frontend
docker build -t njidekadocker/userapp.frontend:latest .
docker push njidekadocker/userapp.frontend:latest

cd ../backend
npm install
docker build -t njidekadocker/userapp.backend:latest .
docker push njidekadocker/userapp.backend:latest
cd ..
```

**4. Update the image references**

Edit `k8/08-backend-deployment.yml` and `k8/10-frontend-deployment.yml` to use the image names you pushed. Also update the host in `k8/12-ingress.yml` to the same hostname you will use for the local TLS certificate.

**5. Create the namespace and application Secret**

Do not commit Kubernetes Secret manifests or base64-encoded credentials. Base64 is encoding, not encryption.

```bash
kubectl apply -f k8/01-namespace.yml
export API_KEY="$(openssl rand -hex 32)"
export MONGO_URI="mongodb://mongodb-service:27017/userdb"
./scripts/create-secret.sh
```

Use your intended MongoDB connection string. Keep the API key and connection string in a secure password manager or secret store; do not paste them into Git. For a production cluster, use an external secret manager and appropriate encryption-at-rest and access controls.

**6. Generate local TLS certificates**

```bash
./scripts/setup-tls.sh your-local-hostname.test
```

The script creates `k8/04-tls-secret.generated.yml`. This file contains a private key and is ignored by Git. The mkcert CA must be trusted by each client device. Do not use mkcert certificates for a public production service.

**7. Deploy to Kubernetes**

Apply the resources in order:

```bash
kubectl apply -f k8/02-configmap.yml
kubectl apply -f k8/05-mongodb-pvc.yml
kubectl apply -f k8/06-mongodb-deployment.yml
kubectl apply -f k8/07-mongodb-service.yml
kubectl apply -f k8/08-backend-deployment.yml
kubectl apply -f k8/09-backend-service.yml
kubectl apply -f k8/10-frontend-deployment.yml
kubectl apply -f k8/11-frontend-service.yml
kubectl apply -f k8/04-tls-secret.generated.yml
kubectl apply -f k8/12-ingress.yml
```

Or use the deployment script after creating the application Secret and TLS manifest:

```bash
chmod +x scripts/deploy.sh scripts/create-secret.sh scripts/setup-tls.sh
./scripts/deploy.sh
```

**8. Configure local hostname resolution**

Get the Minikube IP:

```bash
minikube ip
```

Add the IP and the hostname used when generating the certificate to your `/etc/hosts` file.

**9. Access the application**

Open `https://your-local-hostname.test` using the hostname configured above.

## 📚 Detailed Setup

**1. Backend Setup**
```
cd backend
```

Install dependencies
```
npm install
```

Test locally. Supply a MongoDB connection string and a unique API key through environment variables; the application intentionally has no default credentials.
```bash
export MONGO_URI="mongodb://localhost:27017/userdb"
export API_KEY="$(openssl rand -hex 32)"
node server.js
```

Build Docker image
```
docker build -t your-username/user-app-backend:latest .
```


**2. Frontend Setup**
```
cd frontend
```

No build needed (static HTML)
Just build Docker image
```
docker build -t your-username/user-app-frontend:latest .
```


**3. Local Testing with Docker Compose**

Update frontend/index.html API_URL to:
const API_URL = 'http://localhost:3000/api';

Start all services
```
docker-compose up --build
```

***Access:***

 - Frontend: http://localhost:8080
 - Backend: http://localhost:3000
 - MongoDB: localhost:27017



## ☸️ Kubernetes Components

1. **Namespace (01-namespace.yml)**:
Isolates all resources in the user-app namespace.

2. **ConfigMap (02-configmap.yml)**:
Stores non-sensitive configuration:

   - APP_NAME: Application name
   - MAX_USERS: Maximum allowed users
   - ENVIRONMENT: production/development
   - DEFAULT_ROLE: Default user role

3. **Application Secret**:

Stores the runtime values required by the backend:

- `API_KEY`: Backend API authentication key
- `MONGO_URI`: MongoDB connection string

Create it with `scripts/create-secret.sh`. The generated Secret is not committed to Git. The sample credentials previously present in repository history should be treated as exposed: rotate any value reused in a running environment. Removing the manifest from the current branch does not erase it from Git history.

4. **TLS Secret (04-tls-secret.yml)**:
Stores TLS certificates for HTTPS:

   - tls.crt: SSL certificate
   - tls.key: Private key

5.**PersistentVolumeClaim (05-mongodb-pvc.yml)**:
 Requests 1Gi storage for MongoDB data persistence.
   
6-7. **MongoDB (06-mongodb-deployment.yml, 07-mongodb-service.yml)**: 
   
   - Deployment: Runs MongoDB container
   - Service: Exposes MongoDB on port 27017 internally

8-9. **Backend (08-backend-deployment.yml, 09-backend-service.yml)**
    
  - Deployment: Runs 2 replicas of Node.js API
  - Service: Exposes backend on port 3000 internally

10-11. **Frontend (10-frontend-deployment.yml, 11-frontend-service.yml)**
 
  - Deployment: Runs 2 replicas of Nginx with HTML
  - Service: Exposes frontend on port 80 internally

12. **Ingress (12-ingress.yml)**:
    Routes external HTTPS traffic:
    - https://your-local-hostname.test/api/* → Backend Service
    - https://your-local-hostname.test/* → Frontend Service
    - TLS termination using mkcert certificates



## 🔒 TLS/HTTPS Setup

mkcert creates locally trusted development certificates. The certificate authority must be installed on every client device that needs to trust the certificate. It is not a publicly trusted certificate authority.

Install mkcert, then generate the certificate and ignored Kubernetes Secret manifest:

```bash
# macOS
brew install mkcert
mkcert -install

# From the repository root
./scripts/setup-tls.sh your-local-hostname.test
```

The script creates the certificate files under `tls/` and writes `k8/04-tls-secret.generated.yml`. The generated manifest contains a private key and is excluded by `.gitignore`.

Deploy and verify the generated Secret:

```bash
kubectl apply -f k8/04-tls-secret.generated.yml
kubectl get secret user-app-tls-secret -n user-app
kubectl describe ingress user-app-ingress -n user-app
```

**8. API Endpoints**

- Get configuration
```
curl https://your-local-hostname.test/api/config
```

- Get all users
```
curl https://your-local-hostname.test/api/users
```

- Create user
```
curl -X POST https://your-local-hostname.test/api/users \
  -H "Content-Type: application/json" \
  -H "X-API-Key: ${API_KEY}" \
  -d '{"name":"Test User","email":"test@example.com","role":"admin"}'
```

- Get statistics
```
curl https://your-local-hostname.test/api/stats
```


## 🔧 Testing

**Kubernetes Checks**

- Check all resources
```
kubectl get all -n user-app
```


- Check pods
```
kubectl get pods -n user-app
```


- Check logs
```
kubectl logs -n user-app -l app=backend --tail=50
```


- Check ConfigMap
```
kubectl describe configmap user-app-config -n user-app
```


- Check that the Secret exists without printing its values:
```bash
kubectl get secret user-app-secret -n user-app
```

Avoid using `kubectl get secret -o yaml` in shared terminals, logs, or screenshots because it displays encoded secret data.


- Check TLS Secret

```
kubectl describe secret user-app-tls-secret -n user-app
```


## 🐛 Troubleshooting

**📖 Learning Resources**
 [for details see](docs/TROUBLESHOOTING.md) 



**📊 Monitoring**
[for details see](docs/MONITOING.md)


**🔄 Updating the Application**
[see for details](docs/UPDATING.md)



## 🧹 Cleanup

**Delete all resources**
```
kubectl delete namespace user-app
```

***Or use cleanup script***
```
chmod +x scripts/cleanup.sh
./scripts/cleanup.sh
```

***Stop Minikube***
```
minikube stop
```

***Delete Minikube cluster**
```
minikube delete
```


### 📖 Learning Resources
- Kubernetes Documentation: https://kubernetes.io/docs/home/ 
- Docker Documentation: https://docs.docker.com/
- mkcert GitHub: https://github.com/FiloSottile/mkcert
- Nginx Ingress Controller: https://docs.nginx.com/nginx-ingress-controller/ 


### 🤝 Contributing
Contributions are welcome! Please feel free to submit a Pull Request.

- Fork the repository
- Create your feature branch (git checkout -b feature/AmazingFeature)
- Commit your changes (git commit -m 'Add some AmazingFeature')
- Push to the branch (git push origin feature/AmazingFeature)
- Open a Pull Request


### 👤 Author
**JANE NJIDEKA OBIKWELU** 

- GitHub:[@Dekasrepo] https://github.com/Dekasrepo
- LinkedIn: https://www.linkedin.com/in/jane-obikwelu
- Medium: [@janeobikwelu ](https://medium.com/@janeobikwelu)

### 🙏 Acknowledgments
- Thanks to the Kubernetes community
- mkcert for making local TLS easy
- All contributors who helped improve this project

⭐ If you found this helpful, please give it a star!
