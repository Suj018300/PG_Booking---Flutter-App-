import os
import cloudinary
from cloudinary import uploader
from fastapi import UploadFile

cloudinary.config(
  cloud_name=os.getenv('CLOUDINARY_CLOUD_NAME'),
  api_key=os.getenv('CLOUDINARY_API_KEY'),
  api_secret=os.getenv('CLOUDINARY_API_SECRET'),
  secure=True,
)

async def upload_file(file_obj: UploadFile, folder: str, resource_type: str = "auto") -> str:
    """
    Uploads a FastAPI UploadFile to Cloudinary asynchronously.
    Reads file bytes correctly using `await file_obj.read()`.
    """
    if not file_obj:
        return None

    # ✅ Must await read() to get file bytes
    file_bytes = await file_obj.read()

    # ✅ Now upload to Cloudinary
    res = uploader.upload(
        file_bytes,
        resource_type=resource_type,
        folder=folder
    )

    return res.get("secure_url") or res.get("url")