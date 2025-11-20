from datetime import datetime
from typing import Optional
import uuid

from pydantic import BaseModel


class BookingResponse(BaseModel):
  id: uuid.UUID
  user_id: uuid.UUID
  pg_room_id: uuid.UUID
  start_date: Optional[datetime]
  end_date: Optional[datetime]
  status: str
  create_at: Optional[datetime]


  class Config:
    orm_mode = True