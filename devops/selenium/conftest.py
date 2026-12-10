"""Shared Selenium fixtures for the DineDesk smoke tests.

BASE_URL env var points at the live app, e.g.:
  BASE_URL=http://<EC2-IP>:30000 pytest selenium/ -v
Default is the local Docker Compose app on http://localhost:3000.
Chrome runs headless (no GUI) — the same on Windows, in Jenkins, and on EC2.
"""
import os

import pytest
from selenium import webdriver
from selenium.webdriver.chrome.options import Options


@pytest.fixture(scope="session")
def base_url():
    return os.environ.get("BASE_URL", "http://localhost:3000").rstrip("/")


@pytest.fixture
def driver():
    options = Options()
    options.add_argument("--headless=new")
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1280,720")
    # Selenium 4.6+ (Selenium Manager) downloads the matching ChromeDriver
    # automatically — no chromedriver binary to install by hand.
    driver = webdriver.Chrome(options=options)
    driver.implicitly_wait(10)
    yield driver
    driver.quit()
