import enum
from sqlalchemy import VARCHAR, Boolean, Column, DateTime, ForeignKey, Integer, LargeBinary, Numeric, String, Text, func
from models.base import Base
from sqlalchemy.orm import relationship, Mapped, mapped_column
from datetime import datetime
from sqlalchemy.dialects.postgresql import UUID
import uuid
from sqlalchemy import Enum as SAEnum


class BookingStatus(enum.Enum):
  PENDING = "PENDING"
  CONFIRMED = "CONFIRMED"
  CANCELLED = "CANCELLED"
  COMPLETED = "COMPLETED"


class Booking(Base):
   __tablename__ = 'bookings'
   id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
   user_id = Column(UUID(as_uuid=True), ForeignKey("user.id", ondelete="CASCADE"), nullable=False)
   pg_room_id = Column(UUID(as_uuid=True), ForeignKey("pg_rooms.id", ondelete="CASCADE"), nullable=False)
   start_date = Column(DateTime(timezone=True), nullable=True)
   end_date = Column(DateTime(timezone=True), nullable=True)
   status = Column(SAEnum(BookingStatus, name="booking_status"), nullable=False, server_default=BookingStatus.PENDING.value)
   create_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
   user = relationship('User', back_populates='bookings')
   room = relationship('PGRoom', back_populates='bookings')