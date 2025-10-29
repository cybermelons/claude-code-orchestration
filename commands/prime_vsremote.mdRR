---
description: Prime context for remote VSCode development via Cloudflare Tunnel
---

# Remote Development Context

You are working on a VM server accessible via Cloudflare Tunnel and VSCode Server (code-server).

## Infrastructure
- **VSCode Server**: Running on port 8080, accessible via browser
- **Cloudflare Tunnel**: Routes multiple hostnames to different ports
- **Zellij**: Terminal multiplexer for monitoring services

## Dev Server Requirements

When running ANY dev server, you MUST bind to `0.0.0.0` (not localhost) to allow remote access:

### Node.js/npm (Vite, Next.js, etc.)
```bash
npm run dev -- --host 0.0.0.0 --port <PORT>
```

### Streamlit
```bash
streamlit run app.py --server.address 0.0.0.0 --server.port <PORT>
```

### Python HTTP Server
```bash
python -m http.server <PORT> --bind 0.0.0.0
```

### General Pattern
Always use `--host 0.0.0.0` or `--bind-addr 0.0.0.0` to expose services beyond localhost.

## Port Assignments
- 8080: VSCode Server (code-server)
- 8501: Streamlit apps
- 3000-3010: Node.js dev servers
- 5900, 6080: VNC/noVNC (if using computer-use-demo)

## Cloudflare Tunnel Configuration
Each service needs a hostname mapping in `~/.cloudflared/config.yml`:
- vscode.domain.com → localhost:8080
- app.domain.com → localhost:3000
- etc.

## Important Notes
- Dev servers in this environment are for REMOTE access
- Always check if port is already in use
- Use zellij panes to monitor multiple services
- Services are accessible via Cloudflare-protected URLs