"""URL-friendly slug service.

Small on purpose — the point of this repo is the pipeline around it, not the app.
But it has real logic (and edge cases) so the tests and scanners have something
to work with.
"""

import os
import re

from fastapi import FastAPI
from pydantic import BaseModel

from app import __version__

app = FastAPI(title="Slugifier", version=__version__)

# The environment the container believes it's running in. Set by the deploy.
ENVIRONMENT = os.getenv("APP_ENV", "local")

_slug_strip = re.compile(r"[^a-z0-9]+")


def slugify(text: str) -> str:
    """Turn arbitrary text into a lowercase, hyphenated slug."""
    lowered = text.strip().lower()
    # Collapse any run of non-alphanumeric characters into a single hyphen.
    slug = _slug_strip.sub("-", lowered)
    return slug.strip("-")


class SlugRequest(BaseModel):
    text: str


class SlugResponse(BaseModel):
    original: str
    slug: str


@app.get("/health")
def health() -> dict:
    return {"status": "ok", "version": __version__, "environment": ENVIRONMENT}


@app.post("/slugify", response_model=SlugResponse)
def make_slug(req: SlugRequest) -> SlugResponse:
    return SlugResponse(original=req.text, slug=slugify(req.text))
