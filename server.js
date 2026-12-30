const express = require("express");
const app = express();
app.use(express.json());

app.post("/dispatch-push", async (req, res) => {
  const token = process.env.GITHUB_DISPATCH_TOKEN;
  if (!token) return res.status(500).json({ error: "Falta token" });

  const r = await fetch(
    "https://api.github.com/repos/grimmdai/comprasneso/dispatches",
    {
      method: "POST",
      headers: {
        Accept: "application/vnd.github+json",
        Authorization: `Bearer ${token}`,
        "X-GitHub-Api-Version": "2022-11-28",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ event_type: "neso_push_dispatch" }),
    }
  );

  res.status(r.status).send(await r.text());
});

const port = process.env.PORT || 3000;
app.listen(port, () => console.log("Listening on", port));
