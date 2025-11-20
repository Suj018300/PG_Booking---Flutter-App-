from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from database import get_db
from middleware.auth_middleware import auth_middleware
from models.saved_room import SavedRoom
from models.pg_rooms import PGRoom
from pydantic_schemas.saved_response import SavedResponse


router = APIRouter()


@router.post("/{room_id}")
def toggle_save_room(
    room_id: int,
    db: Session = Depends(get_db),
    auth_details = Depends(auth_middleware)
):
    user_id = auth_details['uid']
    saved = db.query(SavedRoom).filter_by(user_id=user_id, pg_room_id=room_id).first()

    if saved:
        db.delete(saved)
        db.commit()
        return {"message": "Removed from saved"}
    
    # Validate room exists
    if not db.query(PGRoom).filter_by(id=room_id).first():
        raise HTTPException(status_code=404, detail="Room not found")

    new_saved = SavedRoom(user_id=user_id, pg_room_id=room_id)
    db.add(new_saved)
    db.commit()
    db.refresh(new_saved)
    return {"message": "Added to saved"}


@router.get("/", response_model=List[SavedResponse])
def list_saved_rooms(
    db: Session = Depends(get_db),
    auth_details = Depends(auth_middleware)
):
    user_id = auth_details['uid']
    saved = db.query(SavedRoom).filter(SavedRoom.user_id == user_id).all()
    return saved
