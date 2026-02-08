# Chromium with noVNC Remote Desktop

A sandboxed Chromium browser with HTML5 remote desktop (via noVNC/VNC) and Chrome DevTools Protocol (CDP) access.

## Overview

This sandbox provides:
- **Visual browser control** via noVNC HTML5 client (maximum compatibility)
- **Programmatic control** via CDP for AI agents/automation
- **Session persistence** via Blaxel volumes
- **WebSocket** support for both VNC and CDP protocols

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Blaxel Sandbox                           │
│                                                             │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐     │
│  │   Xvfb      │◄───│  Chromium   │───►│    CDP      │     │
│  │  Display    │    │  (visual)   │    │  Port 9222  │     │
│  └──────┬──────┘    └─────────────┘    └──────┬──────┘     │
│         │                                      │            │
│         ▼                                      │            │
│  ┌─────────────┐                               │            │
│  │   x11vnc    │                               │            │
│  │  Port 5900  │                               │            │
│  └──────┬──────┘                               │            │
│         │                                      │            │
│         ▼                                      ▼            │
│  ┌─────────────┐                        ┌─────────────┐     │
│  │   noVNC     │                        │   nginx     │     │
│  │  Port 6080  │                        │  Port 8081  │     │
│  └──────┬──────┘                        └──────┬──────┘     │
│         │                                      │            │
└─────────┼──────────────────────────────────────┼────────────┘
          │                                      │
          ▼                                      ▼
   HTML5 Remote Desktop               CDP API / WebSocket
   (end-user browser)                 (backend automation)
```

## Endpoints

| Endpoint | Port | Protocol | Purpose |
|----------|------|----------|---------|
| `/` | 8081 | HTTP/WS | CDP API |
| `/devtools/page/<id>` | 8081 | WebSocket | CDP WebSocket |
| `/vnc/` | 8081 | HTTP/WS | noVNC client (via nginx) |
| `/websockify` | 8081 | WebSocket | VNC WebSocket |
| Direct noVNC | 6080 | HTTP/WS | noVNC HTML5 client |

## Deployment

```bash
# Deploy the sandbox
bl deploy

# Or build and test locally
docker build -t chromium-novnc .
docker run --init -p 8081:8081 -p 6080:6080 chromium-novnc
```

## Usage

### Remote Desktop (End Users)

Connect to the HTML5 remote desktop:
- Via Blaxel: `https://run.blaxel.ai/<workspace>/sandboxes/chromium-novnc:6080/vnc.html`
- Or via main port: `https://run.blaxel.ai/<workspace>/sandboxes/chromium-novnc/vnc/vnc.html`
- Local: `http://localhost:6080/vnc.html`

### CDP Automation (Backend)

```typescript
import puppeteer from 'puppeteer';

const response = await fetch('https://run.blaxel.ai/<workspace>/sandboxes/chromium-novnc/json/version', {
  headers: { 'X-Blaxel-Authorization': 'Bearer <token>' }
});
const { webSocketDebuggerUrl } = await response.json();

const browser = await puppeteer.connect({
  browserWSEndpoint: webSocketDebuggerUrl,
  headers: { 'X-Blaxel-Authorization': 'Bearer <token>' }
});

const page = await browser.newPage();
await page.goto('https://example.com');
await browser.disconnect();
```

### Using with Playwright

```typescript
import { chromium } from 'playwright';

const browser = await chromium.connectOverCDP({
  endpointURL: 'https://run.blaxel.ai/<workspace>/sandboxes/chromium-novnc',
  headers: { 'X-Blaxel-Authorization': 'Bearer <token>' }
});

const context = browser.contexts()[0];
const page = context.pages()[0] || await context.newPage();
await page.goto('https://example.com');
```

## Session Persistence

Browser data is persisted via Blaxel volumes at `/home/browser/.config/chromium`.

## noVNC Features

- **No plugins required**: Pure HTML5/JavaScript
- **Clipboard support**: Copy/paste between local and remote
- **Scaling**: Automatic scaling to fit browser window
- **Touch support**: Works on tablets and phones

## Comparison with xpra Alternative

| Feature | noVNC | xpra |
|---------|-------|------|
| Compatibility | Excellent | Good |
| Latency | Higher | Lower |
| Bandwidth | Higher | Lower |
| Setup complexity | Simple | Moderate |

Choose noVNC for maximum browser compatibility. Choose xpra for better performance.
