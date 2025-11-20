from fastapi import FastAPI
from models.base import Base
from routes import auth, bookings, rooms, saved
from database import engine


app = FastAPI()
app.include_router(auth.router, prefix="/auth")

app.include_router(rooms.router, prefix="/rooms")
app.include_router(saved.router, prefix="/saved")
app.include_router(bookings.router, prefix="/bookings")

Base.metadata.create_all(engine)