(() => {
  const workerUrl = new URL('flight-worker.js', document.baseURI);
  const serviceWorker = navigator.serviceWorker;
  let installationDeadline;
  let checkNumber = 0;

  function setStatus(status) {
    document.documentElement.dataset.flightOffline = status;
    window.dispatchEvent(new Event('flight-offline-status'));
  }

  function controller() {
    const active = serviceWorker?.controller;
    return active?.scriptURL === workerUrl.href ? active : null;
  }

  function checkCache() {
    const active = controller();
    if (!active) return;
    clearTimeout(installationDeadline);
    const check = ++checkNumber;
    const channel = new MessageChannel();
    const checkDeadline = setTimeout(() => {
      channel.port1.close();
      if (check === checkNumber) setStatus('unavailable');
    }, 5000);
    channel.port1.onmessage = event => {
      channel.port1.close();
      clearTimeout(checkDeadline);
      if (check !== checkNumber) return;
      setStatus(event.data === true ? 'ready' : 'unavailable');
    };
    active.postMessage('flight-offline-status', [channel.port2]);
  }

  if (!serviceWorker) {
    setStatus('unavailable');
    return;
  }

  setStatus('preparing');
  installationDeadline = setTimeout(() => setStatus('unavailable'), 60000);
  serviceWorker.addEventListener('controllerchange', checkCache);
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden) checkCache();
  });
  checkCache();

  serviceWorker.register(workerUrl).then(registration => {
    function watchInstallation() {
      const installing = registration.installing;
      installing?.addEventListener('statechange', () => {
        if (installing.state === 'redundant' && !controller()) {
          clearTimeout(installationDeadline);
          setStatus('unavailable');
        }
      });
    }
    registration.addEventListener('updatefound', watchInstallation);
    watchInstallation();
    checkCache();
  }).catch(() => {
    if (!controller()) {
      clearTimeout(installationDeadline);
      setStatus('unavailable');
    }
  });
})();
