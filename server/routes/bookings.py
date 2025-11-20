from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session, joinedload
from datetime import datetime
from typing import List
from database import get_db
from middleware.auth_middleware import auth_middleware
from models import booking
from models.booking import Booking, BookingStatus
from models.pg_rooms import PGRoom
from pydantic_schemas import booking_response


router = APIRouter()

@router.post("/{room_id}", response_model=booking_response.BookingResponse)
def create_booking(
    room_id: UUID,
    db: Session = Depends(get_db),
    auth_details=Depends(auth_middleware)
):
    user_id = auth_details["uid"]

    room = db.query(PGRoom).filter(PGRoom.id == room_id, PGRoom.is_booked == False).first()
    if not room:
        raise HTTPException(status_code=400, detail="Room not available for booking")

    existing_booking = db.query(Booking).filter_by(user_id=user_id, pg_room_id=room_id).first()
    if existing_booking:
        raise HTTPException(status_code=400, detail="You already booked this room.")

    booking = Booking(
        user_id=user_id,
        pg_room_id=room_id,
        status=BookingStatus.PENDING,
        create_at=datetime.utcnow(),
    )

    db.add(booking)
    db.commit()
    db.refresh(booking)
    return booking



# ✅ 2. Get all bookings for the current user
@router.get("/", response_model=list[booking_response.BookingResponse])
def list_user_bookings(
    db: Session = Depends(get_db),
    auth_details=Depends(auth_middleware),
):
    user_id = auth_details["uid"]
    try:
        user_id = UUID(str(user_id))
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid user id")

    bookings = (
        db.query(Booking)
        .options(joinedload(Booking.room))  # eager load room details
        .filter(Booking.user_id == user_id)
        .order_by(Booking.create_at.desc())
        .all()
    )
    return bookings


# ✅ 3. Get bookings for rooms owned by the current user (PG owner)
@router.get("/owner", response_model=list[booking_response.BookingResponse])
def list_owner_bookings(
    db: Session = Depends(get_db),
    auth_details=Depends(auth_middleware),
):
    owner_id = auth_details["uid"]
    try:
        owner_id = UUID(str(owner_id))
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid owner id")

    bookings = (
        db.query(Booking)
        .options(joinedload(Booking.room))  # eager load room details
        .join(PGRoom, PGRoom.id == Booking.pg_room_id)
        .filter(PGRoom.user_id == owner_id)  # ✅ match PGRoom.user_id not owner_id
        .order_by(Booking.create_at.desc())
        .all()
    )
    return bookings


# ✅ 4. Owner approves booking
@router.put("/{booking_id}/approve")
def approve_booking(
    booking_id: UUID,
    db: Session = Depends(get_db),
    auth_details=Depends(auth_middleware),
):
    owner_id = auth_details["uid"]
    try:
        owner_id = UUID(str(owner_id))
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid owner id")

    booking = (
        db.query(Booking)
        .join(PGRoom, PGRoom.id == Booking.pg_room_id)
        .filter(Booking.id == booking_id, PGRoom.user_id == owner_id)
        .first()
    )
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found or unauthorized")

    booking.status = BookingStatus.CONFIRMED
    booking.room.is_booked = True
    db.commit()
    db.refresh(booking)
    return {"message": "Booking approved", "booking_id": booking_id}


# ✅ 5. Owner rejects booking
@router.put("/{booking_id}/reject")
def reject_booking(
    booking_id: UUID,
    db: Session = Depends(get_db),
    auth_details=Depends(auth_middleware),
):
    owner_id = auth_details["uid"]
    try:
        owner_id = UUID(str(owner_id))
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid owner id")

    booking = (
        db.query(Booking)
        .join(PGRoom, PGRoom.id == Booking.pg_room_id)
        .filter(Booking.id == booking_id, PGRoom.user_id == owner_id)
        .first()
    )
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found or unauthorized")

    booking.status = BookingStatus.CANCELLED
    db.commit()
    db.refresh(booking)
    return {"message": "Booking rejected", "booking_id": booking_id}
