# Selenium — automated tests for a small DineDesk patch

Python + Selenium 4 + pytest, headless Chrome. Three tests only:
homepage loads, sign-in page renders, guest QR/menu route does not crash.
See the docstring in `test_dinedesk_smoke.py` for what is verified against
the real source and what is deliberately out of scope (no login, no order —
no test account is seeded).

## Run locally (Windows, app running on http://localhost:3000)

```powershell
pip install -r selenium/requirements.txt
python -m pytest selenium/ -v
```

## Run against the Minikube deployment

```powershell
$env:BASE_URL = "http://<AWS-IP>:30000"
python -m pytest selenium/ -v
```

## Run in Jenkins

The `Selenium Tests` stage in `Jenkinsfile` installs the requirements and
runs `pytest` with `BASE_URL=http://$(minikube ip):30000`, publishing the
JUnit XML report. Chrome is installed on the AWS host by `ansible/site.yml`.
