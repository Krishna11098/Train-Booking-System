from datetime import datetime, timedelta
from jose import JWTError, jwt
from passlib.context import CryptContext
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy.orm import Session
from sqlalchemy import text
from database import SessionLocal, User
import secrets

# JWT Configuration
SECRET_KEY = "your-secret-key-change-in-production"
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 30

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
security = HTTPBearer()

def verify_password(plain_password, hashed_password):
    return pwd_context.verify(plain_password, hashed_password)

def get_password_hash(password):
    return pwd_context.hash(password)

def create_access_token(data: dict):
    to_encode = data.copy()
    expire = datetime.utcnow() + timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
    return encoded_jwt

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(security),
    db: Session = Depends(get_db)
):
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    
    try:
        payload = jwt.decode(credentials.credentials, SECRET_KEY, algorithms=[ALGORITHM])
        # Token should contain either username (sub) or user_id
        username: str = payload.get("sub")
        user_type: str = payload.get("user_type")
        user_id: int = payload.get("user_id")

        if user_id is None and username is None:
            raise credentials_exception
    except JWTError:
        raise credentials_exception
    # Prefer lookup by user_id if present (more robust), otherwise by username
    if user_id is not None:
        user = db.query(User).filter(User.user_id == user_id).first()
    else:
        user = db.query(User).filter(User.username == username).first()

    if user is None or not getattr(user, "is_active", True):
        # user not found or inactive
        raise credentials_exception

    return user


def get_user_by_username(username: str, db: Session):
    return db.query(User).filter(User.username == username).first()


def get_user_by_id(user_id: int, db: Session):
    return db.query(User).filter(User.user_id == user_id).first()


def create_user(db: Session, username: str, email: str, password: str, first_name: str, last_name: str, phone_number: str = None, user_type: str = "user"):
    """Create a new user using `password_hash` column and default fields from the schema."""
    hashed = get_password_hash(password)
    user = User(
        username=username,
        email=email,
        password_hash=hashed,
        first_name=first_name,
        last_name=last_name,
        phone_number=phone_number,
        user_type=user_type,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return user


def get_user_loyalty_level(db: Session, user_id: int):
    """Call the DB function GetUserLoyaltyLevel if present; fallback to simple mapping."""
    try:
        # Use a raw SQL call to the stored function if available
        result = db.execute(text("SELECT GetUserLoyaltyLevel(:uid)"), {"uid": user_id}).scalar()
        return result
    except Exception:
        # Fallback: map loyalty_points to level
        user = get_user_by_id(user_id, db)
        if not user:
            return None
        points = getattr(user, "loyalty_points", 0) if hasattr(user, "loyalty_points") else 0
        if points >= 1000:
            return "Platinum"
        if points >= 500:
            return "Gold"
        if points >= 100:
            return "Silver"
        return "Bronze"