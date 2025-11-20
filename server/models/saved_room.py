from sqlalchemy import VARCHAR, Boolean, Column, DateTime, ForeignKey, Integer, LargeBinary, Numeric, String, Text, func
from models.base import Base
from sqlalchemy.orm import relationship, Mapped, mapped_column
from datetime import datetime
from sqlalchemy.dialects.postgresql import UUID
import uuid


class SavedRoom(Base):
   __tablename__ = 'saved_rooms'
   
   id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
   user_id = Column(UUID(as_uuid=True), ForeignKey("user.id", ondelete="CASCADE"), nullable=False)
   pg_room_id = Column(UUID(as_uuid=True), ForeignKey("pg_rooms.id", ondelete="CASCADE"), nullable=False)
   create_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
   user = relationship('User', back_populates='saved')
   room = relationship('PGRoom', back_populates='saved_by')