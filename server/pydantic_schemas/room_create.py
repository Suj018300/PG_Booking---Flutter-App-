from typing import Optional

from pydantic import BaseModel


class RoomCreate(BaseModel):
  title: str
  address: str
  city: str
  price: float
  capacity: int
  description: Optional[str] = None
  total_area: Optional[str] = None