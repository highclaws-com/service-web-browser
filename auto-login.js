const url = new URL(location.href);
url.searchParams.set('usr', 'viewer');
url.searchParams.set('pwd', 'admin');
history.replaceState(null, '', url);

const NativeWebSocket = window.WebSocket;
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
let socket = null;
let waiting = false;

async function reloadWhenBack() {
  waiting = true;
  document.documentElement.dataset.reconnecting = '';
  await sleep(5000);
  while (!(await fetch('health').then((r) => r.ok, () => false))) {
    await sleep(2000);
  }
  waiting = false;
  if (socket.readyState !== NativeWebSocket.OPEN) {
    location.reload();
  } else {
    delete document.documentElement.dataset.reconnecting;
  }
}

window.WebSocket = class extends NativeWebSocket {
  constructor(...args) {
    super(...args);
    socket = this;
    this.addEventListener('close', () => {
      if (socket === this && !waiting) {
        reloadWhenBack();
      }
    });
  }
};
