import argparse
from functools import partial
from http import HTTPStatus
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread

from playwright.sync_api import BrowserType, Page, expect, sync_playwright


def browser_smoke(
    chromium: BrowserType, channel: str | None, base: str, screenshot_dir: Path | None
) -> None:
    failures: list[str] = []
    external: list[str] = []
    viewport = {"width": 1280, "height": 800}
    with TemporaryDirectory() as profile:
        context = chromium.launch_persistent_context(profile, channel=channel, viewport=viewport)
        context.set_default_timeout(120_000)
        try:
            page = context.pages[0]
            page.on("pageerror", lambda error: failures.append(str(error)))
            page.on("request", lambda request: external.append(request.url) if request.url.startswith(("https:", "http:")) and not request.url.startswith(base) else None)
            page.goto(base, wait_until="load")
            assert_app_ready(page)
            if screenshot_dir is not None:
                screenshot_dir.mkdir(parents=True, exist_ok=True)
                page.screenshot(path=screenshot_dir / "web-map-online.png")
        finally:
            context.close()

        restarted = chromium.launch_persistent_context(profile, channel=channel, viewport=viewport)
        restarted.set_default_timeout(120_000)
        try:
            restarted.set_offline(True)
            offline = restarted.pages[0]
            offline.on("pageerror", lambda error: failures.append(str(error)))
            response = offline.goto(base, wait_until="load")
            assert response and response.ok and response.from_service_worker, "Offline shell unavailable"
            assert_app_ready(offline)
            assert_cached_chart(offline)
            if screenshot_dir is not None:
                offline.screenshot(path=screenshot_dir / "web-map-offline.png")
            assert_airport_lookup(offline, screenshot_dir)
        finally:
            restarted.close()
    assert not external, external
    assert not failures, failures


def assert_app_ready(page: Page) -> None:
    page.locator("flutter-view").wait_for(state="attached")
    page.wait_for_function("document.documentElement.dataset.flightOffline === 'ready'")
    page.wait_for_function(
        "performance.getEntriesByType('resource').some(entry => entry.name.endsWith('/seattle.png'))"
    )


def assert_cached_chart(page: Page) -> None:
    valid = page.evaluate("""async () => {
      const entry = performance.getEntriesByType('resource').find(item => item.name.endsWith('/seattle.png'));
      const chart = await fetch(entry.name);
      const signature = new Uint8Array((await chart.arrayBuffer()).slice(0, 4));
      return chart.ok && signature.join(',') === '137,80,78,71';
    }""")
    assert valid, "Chart bytes unavailable offline"


def assert_airport_lookup(page: Page, screenshots: Path | None) -> None:
    sizes = ((360, 780), (768, 1024), (1280, 800), (1920, 1080))
    for width, height in sizes:
        page.set_viewport_size({"width": width, "height": height})
        for theme in ("dark", "light"):
            response = page.reload(wait_until="load")
            assert response and response.ok and response.from_service_worker
            assert_app_ready(page)
            accessibility = page.get_by_role("button", name="Enable accessibility")
            accessibility.focus()
            page.keyboard.press("Enter")
            if theme == "light":
                page.get_by_role("button", name="Light mode", exact=True).click()
            page.get_by_role("button", name="Regions & airports").click()
            page.get_by_role("button", name="Central Puget Sound").click()
            directory = page.get_by_role("alertdialog")
            search = directory.get_by_role("textbox", name="Airport name or ID")
            search.click()
            expect(search).to_be_focused()
            search.fill("KSEA")
            content = directory.get_by_role("region", name="Alert")
            expect(content.get_by_text("No fictional airports match this search.")).to_be_visible()
            search.fill(" demo-01 INLET ")
            expect(page.get_by_role("button", name="Cedar Basin")).to_have_count(0)
            page.get_by_role("button", name="Alder Inlet").click()
            expect(page.get_by_text("Runway 08/26: 2600 ft, turf")).to_be_visible()
            expect(page.get_by_text("Fuel: unavailable")).to_be_visible()
            expect(page.get_by_text("Fictional airport data", exact=False)).to_be_visible()
            if screenshots is not None:
                page.screenshot(path=screenshots / f"web-airport-{width}-{theme}.png")
            page.get_by_role("button", name="Close", exact=True).click()
            expect(page.get_by_text("NOTAMs and traffic are unavailable", exact=False)).to_be_visible()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("build", type=Path)
    parser.add_argument("--base", default="/flight-app/")
    parser.add_argument("--channel")
    parser.add_argument("--screenshots", type=Path)
    args = parser.parse_args()

    class Handler(SimpleHTTPRequestHandler):
        def do_GET(self) -> None:
            if not self.path.startswith(args.base):
                self.send_error(HTTPStatus.NOT_FOUND)
                return
            self.path = "/" + self.path[len(args.base):]
            super().do_GET()

        def log_request(self, code: int | str = "-", size: int | str = "-") -> None:
            if str(code).isdigit() and int(code) >= 400:
                super().log_request(code, size)

    handler = partial(Handler, directory=args.build.resolve())
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        thread = Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            with sync_playwright() as playwright:
                browser_smoke(
                    playwright.chromium, args.channel,
                    f"http://127.0.0.1:{server.server_port}{args.base}", args.screenshots,
                )
        finally:
            server.shutdown()


if __name__ == "__main__":
    main()
