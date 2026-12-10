# Best Buy Cloud-Native Store: Final Project

**Name:** Dhruvansh Zala · **Student ID:** 041214130
**Course:** CST8915 Full-stack Cloud-native Development · **Semester:** Fall 2026

## Manager pitch video

🎥 **[Watch the pitch on YouTube](https://youtu.be/TeNrWJM7WKY)** (under 15 minutes)

---

## 1. What I built

A working prototype of an online electronics store for Best Buy:

- **Customers** browse 10 electronics products and place orders on the **store front**.
- **Employees** see incoming orders and mark them complete on the **admin portal**.
- Orders go through **Azure Service Bus** (managed message broker) and are saved, with their status, in **Azure Cosmos DB for MongoDB** (managed database).
- A **store manager** gets a business answer from **Azure Data Explorer**: *which products bring in the most revenue?*
- Everything runs as containers on **Azure Kubernetes Service (AKS)**, and every component has its own **GitHub Actions** pipeline that builds, publishes and deploys it.

## 2. Architecture

![Architecture diagram](docs/architecture.png)

**How one order moves through the system**

1. The customer clicks **Checkout** on `store-front`. Its nginx proxies `POST /order` to `order-service`.
2. `order-service` publishes the order to the **`orders` queue in Azure Service Bus** (AMQP 1.0 over TLS, port 5671) and returns `201 Created` once the broker accepts it.
3. When an employee (or `virtual-worker`) opens the orders list, `makeline-service` **receives the orders from Service Bus** and **inserts them into Cosmos DB** (`orderdb.orders`, status `0 = Pending`).
4. Completing an order calls `PUT /order` on `makeline-service`, which **updates the status in Cosmos DB** (`2 = Complete`).
5. For analytics, a Kubernetes Job exports the orders from Cosmos DB, and they are loaded into **Azure Data Explorer**, where a KQL query answers the manager's question.

## 3. Components, source code, images and pipelines

| Component | Language | What it does | Source code | Docker Hub image | GitHub Actions |
|---|---|---|---|---|---|
| store-front | Vue.js + nginx | Customer website | [bestbuy-store-front](https://github.com/Dzala02/bestbuy-store-front) | [dzala0210/bestbuy-store-front](https://hub.docker.com/r/dzala0210/bestbuy-store-front) | [![ci](https://github.com/Dzala02/bestbuy-store-front/actions/workflows/ci_cd.yaml/badge.svg)](https://github.com/Dzala02/bestbuy-store-front/actions/workflows/ci_cd.yaml) |
| store-admin | Vue.js + nginx | Employee portal | [bestbuy-store-admin](https://github.com/Dzala02/bestbuy-store-admin) | [dzala0210/bestbuy-store-admin](https://hub.docker.com/r/dzala0210/bestbuy-store-admin) | [![ci](https://github.com/Dzala02/bestbuy-store-admin/actions/workflows/ci_cd.yaml/badge.svg)](https://github.com/Dzala02/bestbuy-store-admin/actions/workflows/ci_cd.yaml) |
| order-service | Node.js | Accepts orders, publishes to Service Bus | [bestbuy-order-service](https://github.com/Dzala02/bestbuy-order-service) | [dzala0210/bestbuy-order-service](https://hub.docker.com/r/dzala0210/bestbuy-order-service) | [![ci](https://github.com/Dzala02/bestbuy-order-service/actions/workflows/ci_cd.yaml/badge.svg)](https://github.com/Dzala02/bestbuy-order-service/actions/workflows/ci_cd.yaml) |
| product-service | Rust | Electronics catalog | [bestbuy-product-service](https://github.com/Dzala02/bestbuy-product-service) | [dzala0210/bestbuy-product-service](https://hub.docker.com/r/dzala0210/bestbuy-product-service) | [![ci](https://github.com/Dzala02/bestbuy-product-service/actions/workflows/ci_cd.yaml/badge.svg)](https://github.com/Dzala02/bestbuy-product-service/actions/workflows/ci_cd.yaml) |
| makeline-service | Go | Moves orders from Service Bus to Cosmos DB, updates status | [bestbuy-makeline-service](https://github.com/Dzala02/bestbuy-makeline-service) | [dzala0210/bestbuy-makeline-service](https://hub.docker.com/r/dzala0210/bestbuy-makeline-service) | [![ci](https://github.com/Dzala02/bestbuy-makeline-service/actions/workflows/ci_cd.yaml/badge.svg)](https://github.com/Dzala02/bestbuy-makeline-service/actions/workflows/ci_cd.yaml) |
| virtual-customer | Rust | Simulates customers placing orders | [bestbuy-virtual-customer](https://github.com/Dzala02/bestbuy-virtual-customer) | [dzala0210/bestbuy-virtual-customer](https://hub.docker.com/r/dzala0210/bestbuy-virtual-customer) | [![ci](https://github.com/Dzala02/bestbuy-virtual-customer/actions/workflows/ci_cd.yaml/badge.svg)](https://github.com/Dzala02/bestbuy-virtual-customer/actions/workflows/ci_cd.yaml) |
| virtual-worker | Rust | Simulates employees completing orders | [bestbuy-virtual-worker](https://github.com/Dzala02/bestbuy-virtual-worker) | [dzala0210/bestbuy-virtual-worker](https://hub.docker.com/r/dzala0210/bestbuy-virtual-worker) | [![ci](https://github.com/Dzala02/bestbuy-virtual-worker/actions/workflows/ci_cd.yaml/badge.svg)](https://github.com/Dzala02/bestbuy-virtual-worker/actions/workflows/ci_cd.yaml) |

All seven pipelines finished with **success** (see the badges, or click through to each run). Every image uses the tag `:latest`, published by the pipeline's Release job.

![All seven pipelines completed with success](docs/images/pipelines-all-success.png)

### What I reused and what I changed

All seven components start from the course's **Algonquin Pet Store (On Steroids)** starter repositories by Ramy Mohamed (`ramymohamed10/*-L8`). The first commit in each repo is the unchanged starter code, so the history shows exactly what I changed:

| Repo | Changes |
|---|---|
| product-service | Replaced the pet catalog with 10 electronics products and CAD prices |
| store-front, store-admin | Best Buy branding (blue/yellow nav, text logo, plain background, page titles), new product illustrations, removed pet images |
| virtual-customer | Orders now use real catalog prices instead of random ones, so revenue analytics can be checked |
| order-service, makeline-service, virtual-worker | No code changes: Service Bus and Cosmos DB support already existed and is turned on through configuration |
| All 7 | New CI/CD workflow (adapted from Lab 9): first-run safe, newer action versions, manual trigger, rollout timeout |
| This repo | Kubernetes manifests for Service Bus + Cosmos DB, analytics Jobs and query, architecture, cost estimate, documentation |

I removed the starter's in-cluster **RabbitMQ** and **MongoDB** (replaced by Azure-managed services) and left out the **ai-service** (not needed for the retail workflow; see trade-offs).

## 4. Azure service choices and trade-offs

| Need | Service I chose | Why | Trade-off I considered |
|---|---|---|---|
| Run the containers | **Azure Kubernetes Service**, Free tier | Same Kubernetes skills and manifests as the labs; each service scales and deploys independently | **Free vs Standard (SLA) tier.** The uptime SLA adds about **$104.50/month**. Fine to skip for a prototype, but Best Buy would want it in production |
| Hand off orders asynchronously | **Azure Service Bus**, Basic tier | Fully managed queue, durable messages, nothing to patch; order-service and makeline-service already speak AMQP 1.0, so **no code change** | **Basic vs Standard.** Basic costs almost nothing but supports only queues. Standard adds topics (several services could react to one order) and duplicate detection, for a base monthly fee |
| Store orders and status | **Azure Cosmos DB for MongoDB**, serverless | Works with the existing MongoDB driver (only the connection string changes); serverless means paying per request, which fits 10,000 orders/month | **Serverless vs provisioned throughput.** Serverless is cheapest at low, spiky traffic; at much higher, steady traffic, provisioned RU/s becomes cheaper and more predictable |
| Answer a business question | **Azure Data Explorer** | Built for fast analytics with KQL, with built-in charts; the **free cluster** costs nothing for the prototype | **Cost.** A production Dev/Test cluster is about **$226/month**, the second biggest cost. A cheaper option is an aggregation directly in Cosmos DB, but that puts analytics load on the live order database and has no dashboards |
| Configuration | **ConfigMap** for settings, **Secret** for keys | The Service Bus key and Cosmos DB connection string are created straight from Azure into the Secret and are never written to a file or committed | |
| Delivery | **GitHub Actions + Docker Hub** | Free for public repositories; one pipeline per component, so each deploys on its own | |

**Region:** the cost estimate uses **Canada Central** (Best Buy Canada customers, Canadian data residency). The prototype runs in **Sweden Central** because my Azure for Students subscription has no D-series VM quota in Canada (see troubleshooting).

## 5. Business analytics

**Question:** *Which products bring in the most revenue, and what share of sales does each one make up?*

**Data:** 221 orders (562 order lines) placed by the running application (generated by the application's `virtual-customer` component, which sends orders through the same order-service, Service Bus and makeline path as the store front; I also place a manual order live in the pitch), stored in Cosmos DB.

**How:** `analytics/export-orders-job.yaml` exports the orders from Cosmos DB, `flatten-orders.ps1` turns them into one row per order line, and they are loaded into Azure Data Explorer (free cluster `BestBuyCluster`, database `bestbuy`) together with `products.csv`. The query is in `analytics/revenue-by-product.kql`.

**Result:**

| Product | Units sold | Revenue (CAD) | Share of revenue |
|---|---:|---:|---:|
| UltraBook 15 Laptop | 126 | $151,198.74 | 24.6% |
| Nova X Smartphone 256 GB | 113 | $112,998.87 | 18.4% |
| PlayCore Gaming Console | 143 | $92,948.57 | 15.1% |
| VividView 55-inch 4K Smart TV | 100 | $79,999.00 | 13.0% |
| SlateTab 11 Tablet | 86 | $47,299.14 | 7.7% |
| ClearSight 27-inch QHD Monitor | 129 | $38,698.71 | 6.3% |
| PulseFit Smartwatch | 113 | $37,288.87 | 6.1% |
| QuietPro Wireless Headphones | 101 | $35,348.99 | 5.7% |
| BoomCube Bluetooth Speaker | 106 | $13,778.94 | 2.2% |
| PowerDock 65W USB-C Charger | 123 | $6,148.77 | 1.0% |
| **Total** | **1,140** | **$615,708.60** | **100%** |

![Revenue by product in Azure Data Explorer](docs/images/adx-revenue-chart.png)

**What it means for the manager**

- **Laptops and smartphones bring in 43% of revenue.** They are the products to keep in stock and promote.
- The **gaming console sells the most units (143)** and is third in revenue.
- The **charger sells almost as many units as the laptop (123) but makes only 1% of revenue**, which makes it a good add-on or bundle item rather than a revenue driver.

### How I know the result is correct

I froze the data (stopped both simulators), then calculated the same answer **two independent ways** and compared them:

| Check | Azure Data Explorer | Cosmos DB aggregation (`verify-revenue-job.yaml`) | Match |
|---|---|---|---|
| Order lines | `OrderItems \| count` = **562** | export: 221 orders, **562** lines | ✅ |
| Total revenue | **$615,708.60** | **$615,708.60** | ✅ |
| Laptop units / revenue | 126 / $151,198.74 | 126 / $151,198.74 | ✅ |
| Every line uses the catalog price | mismatches = **0** | (n/a) | ✅ |

Hand check: 126 laptops × $1,199.99 = $151,198.74, and 143 consoles × $649.99 = $92,948.57.

**Evidence**

| | |
|---|---|
| Export from Cosmos DB (221 orders, 562 lines) | ![export](docs/images/analytics-export-221-orders.png) |
| Cosmos DB aggregation (the independent check) | ![cosmos](docs/images/cosmos-verify.png) |
| ADX result table | ![table](docs/images/adx-revenue-table.png) |
| ADX check 1: 562 rows | ![count](docs/images/adx-check-count.png) |
| ADX check 2: $615,708.60 | ![total](docs/images/adx-check-total.png) |
| ADX check 3: 0 price mismatches | ![price](docs/images/adx-check-price.png) |
| ADX free cluster used | ![cluster](docs/images/adx-free-cluster.png) |

## 6. Monthly cost estimate (10,000 orders/month)

Built with the **Azure Pricing Calculator** in **CAD**, region **Canada Central**, pay-as-you-go prices **before student credits**. The exported estimate is in [`docs/azure-pricing-estimate.xlsx`](docs/azure-pricing-estimate.xlsx) (created 2026-12-10, rate shown by the calculator: 1 USD = 1.43 CAD).

| Service | Configuration | Monthly (CAD) |
|---|---|---:|
| Azure Kubernetes Service | Free tier (no SLA), 2 × D2as v5 nodes (2 vCPU, 8 GB), Linux, 730 h | $200.64 |
| Managed Disks | 2 × Standard SSD E10 (128 GiB) node OS disks | $30.52 |
| Load Balancer | Standard, 2 rules, 5 GB processed | $26.16 |
| Public IP addresses | 2 static Standard IPs (store-front, store-admin) | $10.45 |
| Azure Service Bus | Basic, 0.03 million operations | $0.002 |
| Azure Cosmos DB for MongoDB | Serverless, 1 million RU, single region | $0.39 |
| Azure Data Explorer | Dev/Test, 1 × E2ads v5 engine, 1 GB/day, 30-day hot cache, 365-day retention | $225.84 |
| Bandwidth | 5 GB internet egress (first 100 GB free) | $0.00 |
| **Total** | | **$494.00 / month** (≈ $5,928 / year) |

**Usage assumptions**

- **10,000 orders/month**, about **2.5 items per order** (my real data: 562 lines ÷ 221 orders).
- **Service Bus:** 3 operations per order (send, receive, complete) = 30,000 operations.
- **Cosmos DB:** about 50 RU per order (insert, reads, status update) = 0.5 million RU, rounded up to 1 million. Order data is far below 1 GB.
- **AKS:** 2 nodes so one can fail or be upgraded; 1 replica of each service is enough for about 14 orders per hour on average.
- Docker Hub (public images) and GitHub Actions (public repos) are **free**.

**Cost per order:** $494.00 ÷ 10,000 ≈ **$0.05 per order**. Without the paid analytics cluster (using the free ADX cluster, as in the prototype): $268.16 ÷ 10,000 ≈ **$0.03 per order**.

**Where the money goes:** about 95% is always-on compute (AKS nodes and the ADX engine). The managed broker and database cost **under $1/month** at this volume, because both are billed per use.

**Optional production upgrades:** AKS uptime SLA adds about **$104.50/month**; Service Bus Standard adds a base fee (needed only for topics or duplicate detection).

**Pricing sources**

- Azure Pricing Calculator: https://azure.microsoft.com/en-ca/pricing/calculator/ (estimate exported to `docs/azure-pricing-estimate.xlsx`)
- AKS pricing: https://azure.microsoft.com/en-ca/pricing/details/kubernetes-service/
- Service Bus pricing: https://azure.microsoft.com/en-ca/pricing/details/service-bus/
- Cosmos DB pricing: https://azure.microsoft.com/en-ca/pricing/details/cosmos-db/
- Azure Data Explorer pricing: https://azure.microsoft.com/en-ca/pricing/details/data-explorer/
- Managed Disks, Load Balancer, IP Addresses, Bandwidth: https://azure.microsoft.com/en-ca/pricing/details/managed-disks/, …/load-balancer/, …/ip-addresses/, …/bandwidth/

## 7. Deployment instructions

**Prerequisites:** Azure CLI, kubectl, GitHub CLI, an Azure subscription, a Docker Hub account.

**1. Create the Azure services** (Cloud Shell, Bash; `S` is any short unique suffix):
```bash
S=dz41
az group create -n bestbuy-rg -l swedencentral
az servicebus namespace create -g bestbuy-rg -n bestbuy-sb-$S --sku Basic -l swedencentral
az servicebus queue create -g bestbuy-rg --namespace-name bestbuy-sb-$S -n orders
az servicebus namespace authorization-rule create -g bestbuy-rg --namespace-name bestbuy-sb-$S -n bestbuy-app --rights Send Listen
az provider register --namespace Microsoft.DocumentDB
az cosmosdb create -g bestbuy-rg -n bestbuy-cosmos-$S --kind MongoDB --capabilities EnableMongo EnableServerless --locations regionName=swedencentral
# Then set the server version to 6.0: Portal > Cosmos DB account > Features > Update MongoDB server version
az aks create -g bestbuy-rg -n bestbuy-aks -l swedencentral --tier free --nodepool-name masterpool --node-count 1 --node-vm-size Standard_B2as_v2 --generate-ssh-keys
az aks nodepool add -g bestbuy-rg --cluster-name bestbuy-aks -n workerspool --mode User --node-count 1 --node-vm-size Standard_B2as_v2
```

**2. Configure and deploy** (PowerShell):
```powershell
az aks get-credentials -g bestbuy-rg -n bestbuy-aks
cd "Deployment Files"
(Get-Content config-map.yaml) -replace '<SERVICEBUS-NAMESPACE>','bestbuy-sb-dz41' | Set-Content config-map.yaml
kubectl apply -f config-map.yaml

$sbKey = az servicebus namespace authorization-rule keys list -g bestbuy-rg --namespace-name bestbuy-sb-dz41 -n bestbuy-app --query primaryKey -o tsv
$dbUri = az cosmosdb keys list -g bestbuy-rg -n bestbuy-cosmos-dz41 --type connection-strings --query "connectionStrings[0].connectionString" -o tsv
kubectl create secret generic bestbuy-secrets "--from-literal=ORDER_QUEUE_PASSWORD=$sbKey" "--from-literal=ORDER_DB_URI=$dbUri"

kubectl apply -f bestbuy-all-in-one.yaml
kubectl get pods
kubectl get services   # EXTERNAL-IP of store-front and store-admin
```

**3. Set up the pipelines.** In each component repo, add 3 repository **secrets** (`DOCKER_USERNAME`, `DOCKER_PASSWORD` = Docker Hub access token, `KUBE_CONFIG_DATA` = base64 kubeconfig) and 3 **variables** (`DOCKER_IMAGE_NAME` = `bestbuy-<service>:latest`, `DEPLOYMENT_NAME` and `CONTAINER_NAME` = `<service>`). Every push to `main` then builds, publishes and deploys that component. The workflow is in each repo at `.github/workflows/ci_cd.yaml` (a copy is in `Deployment Files/ci_cd.yaml`).

**4. Analytics:** see the commands at the top of each file in `analytics/`.

**Files in this repo**

```
Deployment Files/   bestbuy-all-in-one.yaml, config-map.yaml, secrets.example.yaml, ci_cd.yaml
analytics/          export Job, verification Job, flatten script, products.csv, KQL query
docs/               architecture diagram (png/svg/dot), pricing export, screenshots
```

## 8. Troubleshooting (challenges, what I tried, what I learned)

1. **Cosmos DB would not create: `MissingSubscriptionRegistration`.** My subscription had never used Cosmos DB. I registered the resource provider (`az provider register --namespace Microsoft.DocumentDB`), waited until it said `Registered`, and the create worked.
2. **"EnableServerless is not valid for Mongo accounts with ServerVersion 3.2".** Adding `--server-version 6.0` did not help. I worked out that passing `--capabilities` **replaces** Azure's default list and drops the hidden `EnableMongo` capability, so Azure fell back to MongoDB 3.2. Passing `--capabilities EnableMongo EnableServerless` fixed it.
   ![serverless error](docs/images/troubleshoot-cosmos-serverless-3.2.png)
3. **makeline-service in CrashLoopBackOff; its pipeline's Deploy job timed out.** Its log said *"server reports wire version 8, but this version of the Go driver requires at least 9 (MongoDB 4.4)"*. The CLI had left the account on 3.6, and my first Portal upgrade only went to 4.2. I upgraded to **6.0**, saw the pod still failing for a few more minutes while the upgrade spread, restarted the deployment, and got `pong from database`. Then I re-ran the failed pipeline, and it passed. Lesson: the pipeline was fine; the logs pointed straight at the real cause.
   ![wire version error](docs/images/troubleshoot-makeline-wire-version.png)
   ![version upgrade in the portal](docs/images/troubleshoot-cosmos-upgrade-portal.png)
4. **No VM quota for the cluster.** When I first built AKS on Azure for Students (Lab 8), D2as v4/v5 showed "Size not available" or 0 vCPU quota, and the portal refused B-series sizes for the system node pool. I checked my quotas (Quotas → Compute), found B-series had quota in Sweden Central, and created the cluster with the Azure CLI using `Standard_B2as_v2`. I reused that approach for this project. The cost estimate uses D2as v5 in Canada Central, which is what production would use.
5. **ADX join error: "Inconsistent data types for the join keys (I64, StringBuffer)".** ADX had loaded `Products.id` as text. I convert it in the query with `tolong(id)`.
   ![join type error](docs/images/troubleshoot-adx-join-type.png)
6. **Only 30 orders in the database at first.** Orders stay in the Service Bus queue until makeline-service pulls them, which happens when the worker or admin fetches orders. This is the asynchronous hand-off working as designed, so I let the simulators run faster for a while before the final analytics export.

## 9. Use of generative AI

I used **Claude** (Anthropic, Claude Opus 5.5) as an assistant throughout this project. Claude:

- planned the architecture with me and suggested the Azure services;
- wrote the code changes (electronics catalog, branding, simulator prices, product illustrations), the CI/CD workflow changes, the Kubernetes manifests and the analytics Jobs, script and KQL query;
- gave me step-by-step commands and helped me debug the errors in section 8;
- drafted this README and the architecture diagram from my real results.

**I** created and configured all the Azure resources, deployed the app, set up the GitHub repositories and pipelines, ran the tests and analytics, collected the screenshots, checked the numbers, built the cost estimate in the Azure Pricing Calculator, and recorded the pitch. Commits that Claude helped write are marked `Co-Authored-By: Claude`.

Reference: Anthropic. (2026). *Claude* (Opus 5.5) [Large language model]. https://claude.ai

## 10. Acknowledgments

- Starter code: Algonquin Pet Store (On Steroids), CST8915 course repositories by Ramy Mohamed, based on the Azure Samples AKS Store Demo.
- Microsoft Learn documentation for AKS, Service Bus, Cosmos DB for MongoDB and Azure Data Explorer.
