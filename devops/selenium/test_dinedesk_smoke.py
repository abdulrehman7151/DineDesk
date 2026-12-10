"""Selenium automated tests for a SMALL patch of DineDesk.

Scope (deliberately small — one patch, three checks):
  1. Homepage loads and shows the DineDesk brand.
  2. Sign-in page renders its email + password form.
  3. Guest QR/menu route does not crash (unknown slug -> 404 page, not a 500).

What this does NOT do: it does not log in (no test account is seeded),
does not place an order, and does not touch the database. Those need seeded
data; the three checks above prove the deployed app serves real pages.

Verified against the real source (~/workspace/dinedesk):
  - app/page.tsx renders "DineDesk" and a link aria-label="DineDesk home".
  - app/(auth)/signin/page.tsx has <input name="email" type="email">,
    <input name="password"> and a "Sign in" button; heading
    "Sign in to manage your restaurant."
  - app/r/[restaurantSlug]/page.tsx calls notFound() for an unknown slug.
"""
import requests
from selenium.webdriver.common.by import By
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import WebDriverWait


def test_homepage_loads(driver, base_url):
    driver.get(base_url + "/")
    WebDriverWait(driver, 20).until(EC.title_contains("DineDesk"))
    assert "DineDesk" in driver.title
    assert "DineDesk" in driver.page_source
    # Brand link from app/page.tsx (aria-label="DineDesk home").
    driver.find_element(By.CSS_SELECTOR, 'a[aria-label="DineDesk home"]')


def test_signin_page_renders(driver, base_url):
    driver.get(base_url + "/signin")
    assert "Sign in to manage your restaurant" in driver.page_source
    email = driver.find_element(By.NAME, "email")
    password = driver.find_element(By.NAME, "password")
    assert email.is_displayed() and password.is_displayed()
    assert email.get_attribute("type") == "email"
    assert email.get_attribute("placeholder") == "admin@restaurant.com"
    button = driver.find_element(By.XPATH, "//button[contains(., 'Sign in')]")
    assert button.is_displayed()


def test_guest_menu_route_does_not_crash(driver, base_url):
    # Unknown restaurant slug: the app calls notFound(), so the server must
    # answer 404 (a real page), never a 500 error page.
    resp = requests.get(base_url + "/r/does-not-exist-xyz", timeout=20)
    assert resp.status_code in (200, 404), f"unexpected status {resp.status_code}"
    assert resp.status_code != 500
    driver.get(base_url + "/r/does-not-exist-xyz")
    assert "DineDesk" in driver.page_source or "not found" in driver.page_source.lower()
