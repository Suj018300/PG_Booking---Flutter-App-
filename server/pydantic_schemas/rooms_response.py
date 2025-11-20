from datetime import datetime
from typing import Optional
import uuid
from pydantic import BaseModel


class RoomResponse(BaseModel):
    id: uuid.UUID
    title: str
    address: str
    city: str
    description: str
    price: float
    total_area: str
    capacity: int
    is_booked: bool
    photo_1: str
    photo_2: Optional[str] = None
    photo_3: Optional[str] = None
    video: Optional[str] = None
    create_at: datetime

    class Config:
        orm_mode = True
