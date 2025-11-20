from datetime import datetime
from typing import Optional
import uuid

from pydantic import BaseModel


class SavedResponse(BaseModel):
  id: uuid.UUID
  user_id: uuid.UUID
  pg_room_id: uuid.UUID
  created_at: Optional[datetime]


  class Config:
    orm_mode = True