import os
import cloudinary
from dotenv import load_dotenv
from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form, status
from sqlalchemy.orm import Session
from typing import List, Optional
from database import get_db
from middleware.auth_middleware import auth_middleware
from models.pg_rooms import PGRoom
# from pydantic_schemas import schemas
from pydantic_schemas.rooms_response import RoomResponse
from cloudinary_utils import upload_file

router = APIRouter()

ALLOWED_CITIES = ["Bangalore", "Hyderabad", "Chennai", "Pune", "Mumbai", "Delhi"]

@router.post("/upload", response_model=RoomResponse, status_code=status.HTTP_201_CREATED)
async def upload_room(
    title: str = Form(...),
    description: str = Form(...),
    address: str = Form(...),
    city: str = Form(...),
    price: float = Form(...),
    capacity: int = Form(...),
    total_area: str = Form(...),
    photo_1: UploadFile = File(...),
    photo_2: UploadFile = File(None),
    photo_3: UploadFile = File(None),
    video: UploadFile = File(None),
    db: Session = Depends(get_db),
    auth_details=Depends(auth_middleware)
):
    user_id = auth_details['uid']

    if city not in ALLOWED_CITIES:
        raise HTTPException(status_code=400, detail="Invalid city. Choose from allowed cities.")

    folder = f"pg_renting_app/{user_id}"

    # ✅ Upload each media file (async)
    photo_1_url = await upload_file(photo_1, folder)
    photo_2_url = await upload_file(photo_2, folder) if photo_2 else None
    photo_3_url = await upload_file(photo_3, folder) if photo_3 else None
    video_url = await upload_file(video, folder) if video else None

    new_room = PGRoom(
        title=title,
        description=description,
        address=address,
        city=city,
        price=price,
        capacity=capacity,
        total_area=total_area,
        photo_1=photo_1_url,
        photo_2=photo_2_url,
        photo_3=photo_3_url,
        video=video_url,
        user_id=user_id
    )

    db.add(new_room)
    db.commit()
    db.refresh(new_room)
    return new_room



@router.get("/", response_model=List[RoomResponse])
def list_available_rooms(db: Session = Depends(get_db)):
    rooms = db.query(PGRoom).filter(PGRoom.is_booked == False).all()
    return rooms


@router.get("/my", response_model=List[RoomResponse])
def list_user_rooms(
    db: Session = Depends(get_db),
    auth_details = Depends(auth_middleware)
):
    user_id = auth_details['uid']
    return db.query(PGRoom).filter(PGRoom.user_id == user_id).all()


@router.get("/{room_id}", response_model=RoomResponse)
def get_room_detail(room_id: str, db: Session = Depends(get_db)):
    room = db.query(PGRoom).filter(PGRoom.id == room_id).first()
    if not room:
        raise HTTPException(status_code=404, detail="Room not found")
    return room


@router.delete("/{room_id}", status_code=204)
def delete_room(
    room_id: int,
    db: Session = Depends(get_db),
    auth_details = Depends(auth_middleware)
):
    user_id = auth_details['uid']
    room = db.query(PGRoom).filter_by(id=room_id, owner_id=user_id).first()
    if not room:
        raise HTTPException(status_code=404, detail="Room not found or not yours.")
    db.delete(room)
    db.commit()