from datetime import datetime
from typing import Optional
import uuid

from pydantic import BaseModel


class BookingCreate(BaseModel):
  pg_room_id: uuid.UUID
  start_date: Optional[datetime]
  end_date: Optional[datetime]