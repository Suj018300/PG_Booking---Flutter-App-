from sqlalchemy import TEXT, VARCHAR, Column, DateTime, LargeBinary, String, func
from models.base import Base
from sqlalchemy.orm import relationship, Mapped, mapped_column
from datetime import datetime
from sqlalchemy.dialects.postgresql import UUID
import uuid

class User(Base):
    __tablename__ = 'user'

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name = Column(VARCHAR(100))
    email = Column(VARCHAR(100))
    password = Column(LargeBinary, nullable=True)
    google_id = Column(String, unique=True, nullable=True)
    create_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    rooms = relationship("PGRoom", back_populates="owner", cascade="all, delete-orphan")
    bookings = relationship("Booking", back_populates="user", cascade="all, delete-orphan")
    saved = relationship("SavedRoom", back_populates="user", cascade="all, delete-orphan") 