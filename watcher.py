import time
import random
import subprocess
from playwright.sync_api import sync_playwright

MAX_EXTRA_CHARGE = 21  # Normal baseline (₹11 handling + ₹10 convenience fee); anything above triggers SURCHARGE

CHROME_ARGS = {
    "user_data_dir": "./blinkit-profile",
    "executable_path": "/usr/bin/google-chrome",
    "permissions": ["geolocation"],
    "ignore_default_args": ["--no-sandbox", "--enable-automation"],
    "viewport": {"width": 1280, "height": 800},
    "user_agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
}

def play_beep(times=1):
    sound_file = "/usr/share/sounds/freedesktop/stereo/complete.oga"
    if times > 1:
        subprocess.run(["paplay", sound_file], stderr=subprocess.DEVNULL)
        time.sleep(1.2)  # Wake up sleeping Bluetooth speakers

    for _ in range(times):
        res = subprocess.run(["paplay", sound_file], stderr=subprocess.DEVNULL)
        if res.returncode != 0:
            print("\a", end="", flush=True)
            break
        time.sleep(0.5)

def notify(title, msg):
    subprocess.run(["notify-send", "-u", "critical", "-i", "dialog-information", title, msg])
    play_beep(times=3)
    print(f"\n🔔 [ALERT] {title}: {msg}\n")

with sync_playwright() as p:
    setup_ctx = p.chromium.launch_persistent_context(headless=False, **CHROME_ARGS)
    setup_page = setup_ctx.pages[0] if setup_ctx.pages else setup_ctx.new_page()
    setup_page.goto("https://blinkit.com", wait_until="domcontentloaded", timeout=60000)
    input("👉 Confirm your items are in the cart, then press ENTER here (Chrome will close and watch silently)...")
    
    play_beep(times=1)
    setup_ctx.close()

    bg_ctx = p.chromium.launch_persistent_context(headless=True, **CHROME_ARGS)
    page = bg_ctx.pages[0] if bg_ctx.pages else bg_ctx.new_page()

    is_ready = False
    while True:
        try:
            page.goto("https://blinkit.com", wait_until="domcontentloaded", timeout=60000)
            time.sleep(4)

            is_unavailable = page.locator('text=/currently unavailable/i').first.is_visible()

                        # Wait up to 10s for the cart button ("1 item" or "X items") to render, then click it
            cart_btn = page.locator('div, span, button').filter(has_text="item").filter(has_text="₹").last
            try:
                cart_btn.wait_for(state="visible", timeout=10000)
                cart_btn.click()
                # Wait until "Bill details" or "Items total" appears inside the open drawer
                page.locator('text=/items\\s*total/i').first.wait_for(state="visible", timeout=6000)
            except Exception:
                pass


            bill = page.evaluate("""() => {
                const text = document.body.innerText;
                const lines = text.split('\\n').map(l => l.trim()).filter(Boolean);
                const hasSurgeText = /high demand|surge charge|rain fee|late night fee|partners are busy/i.test(text);

                function getRowAmount(labelRegex) {
                    const idx = lines.findIndex(l => labelRegex.test(l));
                    if (idx === -1) return null;
                    const chunk = lines.slice(idx, idx + 3).join(' ');
                    const matches = [...chunk.matchAll(/₹\\s*(\\d+(?:\\.\\d+)?)/g)];
                    return matches.length ? parseFloat(matches[matches.length - 1][1]) : null;
                }

                const itemsTotal = getRowAmount(/^items\\s*total$/i);
                const grandTotal = getRowAmount(/^grand\\s*total$/i);
                const extraCharge = (itemsTotal !== null && grandTotal !== null)
                    ? Math.round((grandTotal - itemsTotal) * 100) / 100
                    : null;

                return { itemsTotal, grandTotal, extraCharge, hasSurgeText };
            }""")

            has_surcharge = bill["hasSurgeText"] or (
                bill["extraCharge"] is not None and bill["extraCharge"] > MAX_EXTRA_CHARGE
            )

            if is_unavailable:
                store_state = "UNAVAILABLE"
            elif has_surcharge:
                store_state = "OPEN : SURCHARGE"
            else:
                store_state = "OPEN"

            charge_str = f"₹{bill['extraCharge']}" if bill["extraCharge"] is not None else "UNKNOWN"
            print(f"[{time.strftime('%H:%M:%S')}] Store: {store_state} | Items: ₹{bill['itemsTotal']} | Grand: ₹{bill['grandTotal']} | Blinkit charge: {charge_str}")

            if not is_unavailable and not has_surcharge and bill["extraCharge"] is not None:
                is_ready = True
                break
        except Exception as e:
            print("Retrying next cycle:", e)

        time.sleep(300 + random.randint(-20, 20))

    bg_ctx.close()

    if is_ready:
        notify(f"Blinkit OPEN (Extra charge: ₹{bill['extraCharge']})", "Opening Chrome now—tap Pay to complete your order!")
        pay_ctx = p.chromium.launch_persistent_context(headless=False, **CHROME_ARGS)
        pay_page = pay_ctx.pages[0] if pay_ctx.pages else pay_ctx.new_page()
        pay_page.goto("https://blinkit.com", wait_until="domcontentloaded", timeout=60000)
        input("Press ENTER in terminal after you finish paying to close Chrome...")
        pay_ctx.close()
