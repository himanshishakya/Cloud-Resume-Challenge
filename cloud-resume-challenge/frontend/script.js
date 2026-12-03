// Paste your API Gateway Invoke URL here after deploying the backend:
const API_URL = "YOUR_API_GATEWAY_INVOKE_URL";

async function updateVisitorCount() {
  const countEl = document.getElementById("visitor-count");
  if (!countEl) return;

  if (!API_URL || API_URL === "YOUR_API_GATEWAY_INVOKE_URL") {
    countEl.textContent = "Preview (Add API URL)";
    return;
  }

  try {
    const response = await fetch(`${API_URL}/count`, {
      method: "POST",
      headers: { "Content-Type": "application/json" }
    });

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}`);
    }

    const data = await response.json();
    countEl.textContent = data.views ?? "0";
  } catch (err) {
    console.error("Failed to fetch visitor count:", err);
    countEl.textContent = "Unavailable";
  }
}

updateVisitorCount();
