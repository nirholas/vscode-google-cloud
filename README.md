# GCP VS Code

GCP VS Code is a single bash script, `gcp-vscode.sh`, that creates and manages browser-based VS Code (code-server) virtual machines on Google Compute Engine. Each VM is a full environment with its own terminal, filesystem, Docker and dev tools, limited only by your Google Cloud quota and budget, not by a Codespaces plan.

```bash
git clone https://github.com/nirholas/vscode-google-cloud.git
cd vscode-google-cloud
./gcp-vscode.sh setup                  # installs gcloud if needed, signs you in
./gcp-vscode.sh create my-vscode-1     # wait about 2 minutes for first boot
./gcp-vscode.sh url my-vscode-1        # open this in a browser
./gcp-vscode.sh password my-vscode-1
```

It wraps `gcloud compute` and uses [code-server](https://github.com/coder/code-server). No Google Cloud account yet? [Preview every command without one](#try-it-without-a-google-cloud-account).

![VS Code in Browser](https://raw.githubusercontent.com/coder/code-server/main/docs/assets/screenshot.png)

## Why?

| | GitHub Codespaces | GCP VS Code |
|---|---|---|
| **Machine sizes** | 2 to 32 cores | **Any Compute Engine machine type, up to 96 vCPU on `n2-standard-96`** |
| **Max RAM** | 128 GB | **Up to 384 GB on `n2-standard-96`** |
| **Storage** | Up to 128 GB | **Persistent disks up to 64 TB each** |
| **Compute price** | $0.18/hr (2-core), $0.36/hr (4-core) | **About $0.13/hr (4-vCPU `e2-standard-4`)** |
| **Customization** | Container with limited host access | **Full root access to the VM** |
| **Docker** | Inside the dev container | **Full Docker on the host** |

Codespaces figures are from the [GitHub Codespaces docs](https://docs.github.com/en/billing/concepts/product-billing/github-codespaces) and Compute Engine prices are us-central1 list prices at the time of writing. Check both before you budget.

## Quick Start

```bash
# Clone this repo
git clone https://github.com/nirholas/vscode-google-cloud.git
cd vscode-google-cloud

# Make executable
chmod +x gcp-vscode.sh

# One-time setup (installs gcloud CLI, authenticates you)
./gcp-vscode.sh setup

# Set your project ID (optional: the script falls back to `gcloud config get-value project`)
export GCP_PROJECT_ID=your-project-id

# Create your first VS Code instance
./gcp-vscode.sh create my-vscode-1

# Wait ~2 min, then get the URL and password
./gcp-vscode.sh url my-vscode-1
./gcp-vscode.sh password my-vscode-1

# Open the URL in your browser and enter the password
```

No Google Cloud account yet? [Preview every command without one](#try-it-without-a-google-cloud-account).

## What You Get

Each VM comes pre-installed with:

- **VS Code** in your browser (via [code-server](https://github.com/coder/code-server))
- **Node.js 24** + npm (set `GCP_NODE_MAJOR` for another release line)
- **Bun** runtime
- **Docker** + Docker Compose
- **Python 3** + pip
- **Git**, curl, wget, jq, build-essential
- **VS Code extensions** ms-python.python, esbenp.prettier-vscode and dbaeumer.vscode-eslint
- **100% root access**: install anything you want

## Commands

| Command | Description |
|---------|-------------|
| `./gcp-vscode.sh setup` | One-time: install gcloud, authenticate, set project |
| `./gcp-vscode.sh create [name] [zone]` | Create a new VS Code VM |
| `./gcp-vscode.sh list` | List all your VS Code VMs |
| `./gcp-vscode.sh url [name] [zone]` | Get the browser URL |
| `./gcp-vscode.sh password [name] [zone]` | Get the login password |
| `./gcp-vscode.sh ssh [name] [zone]` | SSH directly into a VM |
| `./gcp-vscode.sh stop [name] [zone]` | Stop a VM (saves money) |
| `./gcp-vscode.sh start [name] [zone]` | Start a stopped VM |
| `./gcp-vscode.sh resize [name] [type] [zone]` | Resize VM (e.g., `e2-standard-8`) |
| `./gcp-vscode.sh delete [name] [zone]` | Delete a VM permanently (asks for confirmation) |
| `./gcp-vscode.sh startup-script` | Print the script each VM runs on first boot, so you can read it before you create anything |
| `./gcp-vscode.sh --dry-run <command>` | Print the `gcloud` commands instead of running them |

**Defaults:** name=`vscode-dev-1`, zone=`us-central1-a`, machine=`e2-standard-4`

## Configuration

Configure via environment variables (add to `~/.bashrc` for persistence):

```bash
export GCP_PROJECT_ID=your-project-id      # Defaults to your gcloud config project
export GCP_ZONE=us-central1-a              # Default zone
export GCP_MACHINE_TYPE=e2-standard-4      # VM size
export GCP_DISK_SIZE=50                    # Boot disk in GB (pd-ssd)
export GCP_ALLOWED_CIDR=203.0.113.4/32     # Who may reach port 8080 (default 0.0.0.0/0)
export GCP_NODE_MAJOR=24                   # Node.js release line on the VM
export GCP_DRY_RUN=1                       # Same as --dry-run
```

`GCP_ALLOWED_CIDR` only applies when the `allow-code-server` firewall rule is created. To change an existing rule:

```bash
gcloud compute firewall-rules update allow-code-server --source-ranges=203.0.113.4/32
```

## Machine Types & Pricing

| Machine Type | vCPU | RAM | $/hour | $/day (24/7) | $/month |
|-------------|------|-----|--------|-------------|---------|
| `e2-standard-2` | 2 | 8 GB | $0.07 | $1.61 | $48 |
| `e2-standard-4` | 4 | 16 GB | $0.13 | $3.17 | $95 |
| `e2-standard-8` | 8 | 32 GB | $0.27 | $6.34 | $190 |
| `e2-standard-16` | 16 | 64 GB | $0.54 | $12.96 | $389 |
| `n2-standard-4` | 4 | 16 GB | $0.19 | $4.68 | $140 |
| `n2-standard-8` | 8 | 32 GB | $0.39 | $9.36 | $281 |

> **Tip:** Stop VMs when not using them. A stopped VM stops billing for compute but keeps billing for its disk: roughly $0.28/day for the default 50 GB pd-ssd boot disk (pd-ssd is about $0.17 per GB-month).

To change the size of an existing VM:
```bash
./gcp-vscode.sh resize my-vscode-1 e2-standard-8
```

## Zones

Choose a zone close to you for the best latency:

| Zone | Location |
|------|----------|
| `us-central1-a` | Iowa, USA **(default)** |
| `us-east1-b` | South Carolina, USA |
| `us-west1-a` | Oregon, USA |
| `europe-west1-b` | Belgium |
| `europe-west2-a` | London |
| `asia-east1-a` | Taiwan |
| `asia-northeast1-a` | Tokyo |
| `australia-southeast1-a` | Sydney |

```bash
# Create a VM in London
./gcp-vscode.sh create uk-dev europe-west2-a
```

Full list: `gcloud compute zones list`

## Examples

### Run 5 instances for different projects
```bash
./gcp-vscode.sh create frontend-app
./gcp-vscode.sh create backend-api
./gcp-vscode.sh create ml-training e2-standard-16  # beefier VM
./gcp-vscode.sh create mobile-app
./gcp-vscode.sh create devops-infra

# See all of them
./gcp-vscode.sh list
```

### Daily workflow
```bash
# Morning: start your VMs
./gcp-vscode.sh start frontend-app
./gcp-vscode.sh start backend-api

# Get URLs
./gcp-vscode.sh url frontend-app
./gcp-vscode.sh url backend-api

# Evening: stop to save money
./gcp-vscode.sh stop frontend-app
./gcp-vscode.sh stop backend-api
```

### Preview a whole session with no cloud account

`examples/dry-run-tour.sh` walks through create, list, url, password, resize, stop, start and delete in dry-run mode, so you can read exactly which `gcloud` commands each step runs:

```bash
./examples/dry-run-tour.sh
```

See [Try it without a Google Cloud account](#try-it-without-a-google-cloud-account).

### Lock the VM down to your own IP
```bash
curl -s https://api.ipify.org   # prints your public IP
GCP_ALLOWED_CIDR=203.0.113.4/32 ./gcp-vscode.sh create private-dev
```

### Clone repos into your VM
Once in VS Code (browser), open the terminal and:
```bash
git clone https://github.com/you/your-repo.git
cd your-repo
npm install  # or bun install, pip install, etc.
```

## Try it without a Google Cloud account

`--dry-run` (or `GCP_DRY_RUN=1`) prints every `gcloud` command the script would run and runs none of them. It needs no gcloud install, no login and no billing. It does need a project ID in `GCP_PROJECT_ID`, which can be any string:

```bash
export GCP_PROJECT_ID=demo-project
./gcp-vscode.sh --dry-run create my-vscode-1 europe-west2-a
./gcp-vscode.sh --dry-run resize my-vscode-1 e2-standard-8 europe-west2-a
./gcp-vscode.sh startup-script          # what each VM runs on first boot
./examples/dry-run-tour.sh              # the whole lifecycle, step by step
```

The VM name is validated before anything else happens, so a name Compute Engine would reject (uppercase letters, underscores, more than 63 characters) fails immediately with an explanation.

## Advanced

### Add HTTPS with a custom domain

SSH into the VM, become root and set up Caddy:
```bash
./gcp-vscode.sh ssh my-vscode-1
sudo -i
```

Then, as root on the VM:
```bash
apt-get install -y debian-keyring debian-archive-keyring apt-transport-https
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | tee /etc/apt/sources.list.d/caddy-stable.list
apt-get update && apt-get install caddy

cat > /etc/caddy/Caddyfile << EOF
vscode.yourdomain.com {
    reverse_proxy localhost:8080
}
EOF

systemctl restart caddy
```

Point your DNS A record to the VM's external IP.

### Use a static IP

```bash
# Reserve a static IP in the VM's region
gcloud compute addresses create my-static-ip --region=us-central1

# Get the reserved IP
gcloud compute addresses describe my-static-ip --region=us-central1 --format='get(address)'

# Assign it (VM must be stopped)
./gcp-vscode.sh stop my-vscode-1
gcloud compute instances delete-access-config my-vscode-1 --zone=us-central1-a
gcloud compute instances add-access-config my-vscode-1 --zone=us-central1-a --address=YOUR_STATIC_IP
./gcp-vscode.sh start my-vscode-1
```

### Change the password
```bash
./gcp-vscode.sh ssh my-vscode-1
sudo nano /root/.config/code-server/config.yaml   # edit the password field
sudo systemctl restart code-server@root
```
`./gcp-vscode.sh password` reads the original password from `/root/.code-server-credentials`, so it will not show a password you changed here.

### Install additional VS Code extensions
Through the browser UI, or via SSH (code-server runs as root, so install as root):
```bash
sudo code-server --install-extension ms-azuretools.vscode-docker
```

## Prerequisites

- A [Google Cloud account](https://cloud.google.com/) (free tier includes $300 credits)
- A GCP project with billing enabled
- Linux or macOS terminal (or WSL on Windows)

## How It Works

1. The script creates a Google Compute Engine VM with Ubuntu 24.04
2. A startup script installs code-server, Node.js, Bun, Docker and dev tools on first boot. It leaves a marker file, so later boots (after `stop` and `start`) do not reinstall anything or rotate the password
3. A firewall rule opens port 8080 to `GCP_ALLOWED_CIDR` (default: everywhere)
4. code-server runs on port 8080 with a random 20-character password, stored root-only
5. You access VS Code at `http://VM_IP:8080`

code-server is served over plain HTTP. Restrict `GCP_ALLOWED_CIDR` to your own address, or put HTTPS in front of it (see [Add HTTPS with a custom domain](#add-https-with-a-custom-domain)), before you open anything sensitive.

## Troubleshooting

**"serviceAccount not found" error**  
Your project's default service account was deleted. The script uses `--no-service-account` to avoid this. Make sure you have the latest version.

**Can't connect to the URL**  
Wait 2-3 minutes after creation for code-server to install. Check VM status with `./gcp-vscode.sh list`.

**Forgot the password**  
Run `./gcp-vscode.sh password my-vscode-1`. It SSHes in and reads the root-only credentials file with `sudo`, so your account needs permission to SSH to the VM and use `sudo` (the default for project owners and editors).

**IP changed after restart**  
Ephemeral IPs change on stop/start. Run `./gcp-vscode.sh url my-vscode-1` for the new IP, or set up a static IP.

**Quota limit reached**  
Request a quota increase at [console.cloud.google.com/iam-admin/quotas](https://console.cloud.google.com/iam-admin/quotas).

## Development

Tests run the real script against a recording `gcloud` stub, so they need no Google Cloud account and never touch a project:

```bash
./tests/gcp-vscode.test.sh   # or: make test
make lint                    # shellcheck, if installed
```

## FAQ

### How do I run VS Code in the browser on Google Cloud?

Run `./gcp-vscode.sh create my-vscode-1`. The script creates an Ubuntu 24.04 Compute Engine VM whose startup script installs code-server, then `./gcp-vscode.sh url my-vscode-1` prints the address (`http://VM_IP:8080`) and `./gcp-vscode.sh password my-vscode-1` prints the generated password.

### How many VS Code instances can I run?

As many VMs as your Compute Engine quota and budget allow. Each `create` makes an independent VM, and `list` shows them all. Request a quota increase in the Google Cloud console if you hit a limit.

### How much does it cost?

You pay Google Compute Engine prices for the VM and its disk. The README's pricing table lists `e2-standard-4` (the default) at about $0.13 per hour at us-central1 list prices at the time of writing. A stopped VM bills only for its disk, so run `./gcp-vscode.sh stop <name>` when you finish. Check current prices before you budget.

### Is it secure? The URL is plain HTTP.

By default port 8080 is open to `0.0.0.0/0` and code-server is served over plain HTTP, behind a random 20-character password. Set `GCP_ALLOWED_CIDR` to your own address (for example `203.0.113.4/32`) before `create`, and put HTTPS in front with the Caddy steps under [Advanced](#add-https-with-a-custom-domain). The password is stored root-only on the VM.

### Can I try the script without a Google Cloud account?

Yes. `./gcp-vscode.sh --dry-run create my-vscode-1` prints the `gcloud` commands without running them or needing gcloud, a login or billing. `./examples/dry-run-tour.sh` walks the whole lifecycle, and `./tests/gcp-vscode.test.sh` runs the script against a recording gcloud stub.

### How is this different from GitHub Codespaces?

You get any Compute Engine machine type, persistent disks, full root and Docker on the host, and you pay Google directly. In exchange you manage the VM yourself: there is no automatic idle shutdown, and you secure the port. See the comparison table at the top.

### How do I resize, stop or delete a VM?

`./gcp-vscode.sh resize <name> e2-standard-8`, `stop <name>` and `delete <name>` (which asks for confirmation). Zones are an optional last argument.

### Which tools are on the VM?

Node.js 24 (set `GCP_NODE_MAJOR` for another line), Bun, Docker with Compose, Python 3 with pip, git, curl, wget, jq and build-essential. `./gcp-vscode.sh startup-script` prints exactly what runs on first boot.

## License

All rights reserved. See [LICENSE](LICENSE).

## Contributing

PRs welcome! Ideas for improvements:
- [ ] Terraform/Pulumi config for infrastructure-as-code
- [ ] Preemptible/spot instance support (even cheaper)
- [ ] Auto-stop after idle timeout
- [ ] Multi-user support with individual passwords
- [ ] Tailscale integration for private access
- [ ] Snapshot/restore for VM state

## Star History

[![Star History Chart](https://api.star-history.com/svg?repos=nirholas/vscode-google-cloud&type=Date)](https://www.star-history.com/#nirholas/vscode-google-cloud&Date)

<!-- three.ws:growth -->
## Support the project

If vscode-google-cloud saves you time, **[star it on GitHub](https://github.com/nirholas/vscode-google-cloud)**. Stars are how other developers and AI agents find the repositories worth trusting, and they cost you one click.

Know someone who would use it? [Post on X](https://twitter.com/intent/tweet?text=vscode-google-cloud%3A%20Run%20unlimited%20VS%20Code%20instances%20in%20your%20browser%20using%20Google%20Cloud&url=https%3A%2F%2Fgithub.com%2Fnirholas%2Fvscode-google-cloud) · [Share on Bluesky](https://bsky.app/intent/compose?text=vscode-google-cloud%3A%20Run%20unlimited%20VS%20Code%20instances%20in%20your%20browser%20using%20Google%20Cloud%20https%3A%2F%2Fgithub.com%2Fnirholas%2Fvscode-google-cloud) · [Share on LinkedIn](https://www.linkedin.com/sharing/share-offsite/?url=https%3A%2F%2Fgithub.com%2Fnirholas%2Fvscode-google-cloud) · [Submit to Hacker News](https://news.ycombinator.com/submitlink?u=https%3A%2F%2Fgithub.com%2Fnirholas%2Fvscode-google-cloud&t=vscode-google-cloud%3A%20Run%20unlimited%20VS%20Code%20instances%20in%20your%20browser%20using%20Google%20Cloud) · [Share on Reddit](https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fnirholas%2Fvscode-google-cloud&title=vscode-google-cloud%3A%20Run%20unlimited%20VS%20Code%20instances%20in%20your%20browser%20using%20Google%20Cloud)

## Built for AI agents too

Coding agents and LLM tooling can read this repo directly: [AGENTS.md](./AGENTS.md), [llms.txt](./llms.txt), [llms-full.txt](./llms-full.txt). Point an agent at `https://github.com/nirholas/vscode-google-cloud` and it has the context it needs.

## More from the same author

- [All repositories by nirholas](https://github.com/nirholas/nirholas#readme): the full catalog, grouped by topic
- [three.ws](https://three.ws): the platform for 3D AI agents with Solana wallets, a skill marketplace and x402 payments
- Questions or ideas: [open an issue](https://github.com/nirholas/vscode-google-cloud/issues) or [start a discussion](https://github.com/nirholas/vscode-google-cloud/discussions)

## Contributors

[![Contributors](https://contrib.rocks/image?repo=nirholas/vscode-google-cloud)](https://github.com/nirholas/vscode-google-cloud/graphs/contributors)

<!-- /three.ws:growth -->
