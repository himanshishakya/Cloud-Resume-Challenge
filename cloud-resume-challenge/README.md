# Cloud Resume Challenge — Starter Repo (AWS Free Tier)

Based on Riya Ranjan's [Major Cloud Projects To Get Hired](https://www.youtube.com/watch?v=Y66H_GZowGk).

## Project Structure
- `frontend/index.html`, `style.css`, `script.js` — Responsive resume site + live visitor counter
- `backend/lambda_function.py` — Python 3.12 AWS Lambda function updating an atomic counter in DynamoDB
- `infra/cloudshell-deploy.sh` — Browser-only AWS CloudShell script (no local AWS CLI or Terraform install required)

## Browser-Only Deployment Steps
1. **Push to GitHub**: Create a new GitHub repo and upload/push these files (or upload directly in GitHub web UI).
2. **Open AWS CloudShell**: Sign in to AWS Management Console -> click the CloudShell (`>_`) icon in the top bar.
3. **Clone & Run**:
   ```bash
   git clone <your-github-repo-url>
   cd <your-repo-name>
   chmod +x infra/cloudshell-deploy.sh
   ./infra/cloudshell-deploy.sh
   ```
4. **CloudFront (CDN + HTTPS)**:
   - Open **CloudFront** in AWS Console -> **Create distribution**.
   - Select your newly created S3 bucket as Origin, enable **Origin Access Control (OAC)** (copy/update the S3 bucket policy when prompted).
   - Set **Default root object** to `index.html`.
   - Once deployed, open your `https://<id>.cloudfront.net` URL and watch the visitor counter increment!
5. **Route 53 (Optional)**: Connect a custom domain to CloudFront via Route 53 (note: Route 53 hosted zones cost ~$0.50/month + domain registration; CloudFront's default HTTPS domain is free).

## Interview Explanation (STAR Format)
- **Situation**: Traditional PDF resumes are static and don't demonstrate live cloud engineering skills to recruiters.
- **Task**: Build a serverless, globally distributed resume website with a real-time visitor counter using AWS Free Tier services.
- **Action**: Hosted the static frontend on Amazon S3 behind Amazon CloudFront (Content Delivery Network) for low-latency HTTPS delivery, and built a serverless backend using Amazon API Gateway, AWS Lambda (Python), and Amazon DynamoDB atomic counters.
- **Result**: Achieved a zero-server, scalable resume site with automated visitor tracking and hands-on experience across storage, CDN, DNS, serverless compute, IAM, and NoSQL databases.
