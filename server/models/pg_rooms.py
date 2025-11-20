from sqlalchemy import VARCHAR, Boolean, Column, DateTime, ForeignKey, Integer, LargeBinary, Numeric, String, Text, func
from models.base import Base
from sqlalchemy.orm import relationship, Mapped, mapped_column
from datetime import datetime
from sqlalchemy.dialects.postgresql import UUID
import uuid

class PGRoom(Base):
   __tablename__ = 'pg_rooms'
   id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
   title = Column(VARCHAR(255), nullable=False)
   address = Column(Text, nullable=False)
   photo_1 = Column(Text, nullable=False) # required
   photo_2 = Column(Text, nullable=True)
   photo_3 = Column(Text, nullable=True)
   video = Column(Text, nullable=True)
   city = Column(VARCHAR(50), nullable=False)
   description = Column(Text, nullable=False)
   price = Column(Numeric, nullable=False)
   total_area = Column(VARCHAR(100), nullable=False)
   capacity = Column(Integer, nullable=False)
   is_booked = Column(Boolean, default=False, server_default='false')
   create_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
   user_id = Column(UUID(as_uuid=True), ForeignKey("user.id", ondelete="CASCADE"), nullable=False)

   owner = relationship('User', back_populates='rooms')
   bookings = relationship('Booking', back_populates='room', cascade="all, delete-orphan")
   saved_by = relationship('SavedRoom', back_populates='room', cascade="all, delete-orphan")