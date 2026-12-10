# Oracle Cloud Setup — account, API key and OCIDs (Windows Chrome)

**Author:** Abdul Rehman (solo) · **Deadline:** 11 December 2026
**Time:** ~30–60 minutes, most of it waiting for verification. Do this
**before** `terraform-oci/` — Terraform cannot run without the values below.

**No secrets in this document.** Every OCID / fingerprint / key shown here
is a placeholder in the right shape. Your real values go only into
`terraform-oci/terraform.tfvars` (never committed) and, for the API key,
into `C:\Users\<you>\.oci\` on your own machine.

---

## 1. Create the Oracle Cloud account (you only — ~15 min)

1. In **Chrome on Windows** go to https://cloud.oracle.com and click
   **Sign up** / **Start for free**.
2. Enter your **email** (use the one you can access for OTP) and choose a
   **password**. Oracle sends a verification email — open it and verify.
3. Fill in the account details: your **name**, **country/region**
   (Pakistan), and choose your **home region**. Pick the region you will
   actually use — it **cannot be changed afterwards**. Recommended:
   **ap-mumbai-1 (Mumbai)** — closest to Pakistan. Fallbacks if capacity
   is a problem later are listed in §6; they are regions you run
   Terraform in, not a change of home region.
4. **Phone verification:** enter your mobile number, receive the OTP
   (SMS/call) and enter it.
5. **Card verification:** enter a debit/credit card. Oracle places a
   small temporary authorisation hold to verify the card (it is released;
   it is **not** a charge). This step is required even for the free tier,
   and only you can do it — an assistant cannot enter your card.
6. Choose the **Free Tier** (not a paid trial upgrade) and finish. You
   land on the Oracle Cloud Console.

> If signup asks for a company name, your own name is fine for a student
> project. If the card step fails, use a different card — do not keep
> retrying the same one many times in a row.

## 2. Create a compartment (optional but tidy — 2 min)

The root compartment (your tenancy) works fine, but a named compartment
makes the demo cleaner.

1. Console menu (☰ top left) → **Identity & Security** → **Compartments**.
2. **Create Compartment** → name `dinedesk-devops`, description
   `DineDesk DevOps semester project`, parent = your tenancy (root).
3. Click the compartment name in the list — the **OCID** is shown on its
   details page. It looks like:
   `ocid1.compartment.oc1..PLACEHOLDER`
   Copy it — this is `compartment_ocid` in `terraform.tfvars`.
   (If you skip this step, use your **tenancy OCID** as the compartment.)

## 3. Copy your Tenancy OCID and User OCID (2 min)

1. **Tenancy OCID:** click your **Profile icon (top right)** →
   **Tenancy: \<your tenancy name\>**. The OCID is on that page:
   `ocid1.tenancy.oc1..PLACEHOLDER`
   Copy it — this is `tenancy_ocid`.
2. **User OCID:** Profile icon → **User Settings** (or Identity &
   Security → Domains → Users → your name). The OCID is on the user
   details page: `ocid1.user.oc1..PLACEHOLDER`
   Copy it — this is `user_ocid`.

## 4. Generate an SSH key pair (Windows Terminal — 1 min)

Terraform needs your **public** key; Ansible/SSH need your **private** key.

```powershell
ssh-keygen -t rsa -b 2048 -f C:\Users\<you>\.ssh\dinedesk-devops-key
# Press Enter twice at the passphrase prompt (empty passphrase is fine for the demo)
```

This creates two files:

- `C:\Users\<you>\.ssh\dinedesk-devops-key.pub` → `ssh_public_key_path`
- `C:\Users\<you>\.ssh\dinedesk-devops-key` (no extension, private) → `ssh_private_key_path`

Never share, email or commit the private key. On Windows, right-click the
private key file → Properties → Security, and make sure only your Windows
user can read it (SSH on WSL will refuse a key that is too open:
`chmod 400` the key inside WSL if Ansible complains).

## 5. Generate an OCI API key (5 min)

Terraform talks to Oracle with an API key, not your console password.

1. Profile icon (top right) → **User Settings** → on the left, under
   **Resources**, click **API Keys**.
2. **Add API Key** → **Generate API Key Pair** → **Download Private Key**.
   Save it as `C:\Users\<you>\.oci\oci-api-key.pem` (create the `.oci`
   folder first if it does not exist). **Download it now — Oracle shows
   it only once.**
3. The dialog also shows a **config file snippet** like this (values are
   placeholders — yours will differ):

   ```ini
   [DEFAULT]
   user=ocid1.user.oc1..PLACEHOLDER
   fingerprint=aa:bb:cc:dd:ee:ff:00:11:22:33:44:55:66:77:88:99
   tenancy=ocid1.tenancy.oc1..PLACEHOLDER
   region=ap-mumbai-1
   key_file=C:/Users/<you>/.oci/oci-api-key.pem
   ```

   Copy the **fingerprint** from it — this is `fingerprint` in
   `terraform.tfvars`. Optionally also save the snippet as
   `C:\Users\<you>\.oci\config` (same folder as the key) — the OCI CLI
   uses it, Terraform here uses `terraform.tfvars` instead.
4. Click **Add**. The key now appears in the API Keys list with the same
   fingerprint. If you lose the `.pem`, delete that key here and generate
   a new one — do not try to recover the lost file.

## 6. What goes where

| Value | Where you copy it from | Where it goes |
|---|---|---|
| `tenancy_ocid` | Profile → Tenancy page (§3) | `terraform-oci/terraform.tfvars` |
| `user_ocid` | Profile → User Settings (§3) | `terraform-oci/terraform.tfvars` |
| `fingerprint` | API key dialog (§5) | `terraform-oci/terraform.tfvars` |
| `private_key_path` | Path to the downloaded `.pem` (§5) | `terraform-oci/terraform.tfvars` |
| `region` | Your chosen region (§1) | `terraform-oci/terraform.tfvars` |
| `compartment_ocid` | Compartments page (§2) | `terraform-oci/terraform.tfvars` |
| `ssh_public_key_path` | `ssh-keygen` output (§4) | `terraform-oci/terraform.tfvars` |
| `ssh_private_key_path` | `ssh-keygen` output (§4) | `terraform-oci/terraform.tfvars` + `ansible/inventory.ini` |

## 7. Capacity fallback — if Ampere Always Free is full

`VM.Standard.A1.Flex` free capacity is often exhausted in
`ap-mumbai-1`. `terraform apply` then fails with **"Out of host
capacity"**. That is an Oracle capacity limit, not an error in this
project. In order:

1. **Retry** the same `terraform apply` a few times, at a different time
   of day — capacity frees up as other free instances are deleted.
2. **Change region** — edit only the `region` value in
   `terraform.tfvars`. The Ubuntu image is looked up per region
   (`data "oci_core_images"`), so no code change is needed. Try in this
   order:
   1. `ap-mumbai-1` — Mumbai (default, closest to Pakistan)
   2. `ap-hyderabad-1` — Hyderabad
   3. `ap-singapore-1` — Singapore
   4. `us-ashburn-1` — US East (usually the most free capacity)
3. Keep the region consistent: the same region in `terraform.tfvars`,
   in the console when you check the instance, and in `~/.oci/config`
   if you created one.

## 8. Checklist before you run Terraform

- [ ] Oracle Cloud Console opens in Chrome on Windows.
- [ ] `terraform-oci/terraform.tfvars` exists (copied from
      `terraform.tfvars.example`) and every placeholder is replaced.
- [ ] `C:\Users\<you>\.oci\oci-api-key.pem` exists and is **not** in git.
- [ ] `C:\Users\<you>\.ssh\dinedesk-devops-key` + `.pub` exist.
- [ ] `terraform --version` works in Windows Terminal.
- [ ] You know your fallback region if `ap-mumbai-1` is full (§7).
