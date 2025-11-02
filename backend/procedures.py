from fastapi import APIRouter, Depends, HTTPException, status
from typing import Any, Dict, List
from database import engine
import auth
from sqlalchemy import text

router = APIRouter(prefix="/procedures", tags=["procedures"])


def _rows_from_cursor(cursor) -> List[Dict[str, Any]]:
    cols = [c[0] for c in cursor.description] if cursor.description else []
    rows = cursor.fetchall()
    return [dict(zip(cols, row)) for row in rows]


@router.get("/revenue_report/{railway_id}")
def revenue_report(railway_id: int, current_user=Depends(auth.get_current_user)):
    # Only admin can run this
    if getattr(current_user, "user_type", None) != "admin":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized")

    conn = engine.raw_connection()
    try:
        cursor = conn.cursor()
        cursor.execute("CALL GenerateRevenueReport(%s)", (railway_id,))
        result = _rows_from_cursor(cursor)
        return {"result": result}
    finally:
        try:
            cursor.close()
        except Exception:
            pass
        conn.close()


@router.get("/analyze_user_activity")
def analyze_user_activity(current_user=Depends(auth.get_current_user)):
    if getattr(current_user, "user_type", None) != "admin":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized")

    conn = engine.raw_connection()
    try:
        cursor = conn.cursor()
        cursor.execute("CALL AnalyzeUserActivity()")
        result = _rows_from_cursor(cursor)
        return {"result": result}
    finally:
        try:
            cursor.close()
        except Exception:
            pass
        conn.close()


@router.get("/schedule_maintenance")
def schedule_maintenance(current_user=Depends(auth.get_current_user)):
    if getattr(current_user, "user_type", None) != "admin":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized")

    conn = engine.raw_connection()
    try:
        cursor = conn.cursor()
        cursor.execute("CALL ScheduleTrainMaintenance()")
        result = _rows_from_cursor(cursor)
        return {"result": result}
    finally:
        try:
            cursor.close()
        except Exception:
            pass
        conn.close()


@router.post("/book_train_tickets")
def book_train_tickets(payload: Dict[str, Any], current_user=Depends(auth.get_current_user)):
    """Call stored procedure BookTrainTickets with OUT parameters.

    Payload keys: p_user_id, p_train_id, p_passengers_count, p_payment_method
    Permission: admin or the user themselves
    """
    required = ["p_user_id", "p_train_id", "p_passengers_count", "p_payment_method"]
    if not all(k in payload for k in required):
        raise HTTPException(status_code=400, detail=f"Missing one of required fields: {required}")

    # permission check
    if not (getattr(current_user, "user_type", None) == "admin" or getattr(current_user, "user_id", None) == payload.get("p_user_id")):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to book for this user")

    p_user_id = payload["p_user_id"]
    p_train_id = payload["p_train_id"]
    p_passengers_count = payload["p_passengers_count"]
    p_payment_method = payload["p_payment_method"]

    conn = engine.raw_connection()
    try:
        cursor = conn.cursor()
        # Call the procedure and set OUT variables
        cursor.execute(
            "CALL BookTrainTickets(%s, %s, %s, %s, @out_booking_id, @out_pnr, @out_message)",
            (p_user_id, p_train_id, p_passengers_count, p_payment_method),
        )
        # fetch possible result set(s) if proc SELECTed anything
        try:
            result_rows = _rows_from_cursor(cursor)
        except Exception:
            result_rows = []

        # Now fetch OUT parameters
        cursor.execute("SELECT @out_booking_id as booking_id, @out_pnr as pnr, @out_message as message")
        out_row = cursor.fetchone()
        out = None
        if out_row:
            # map columns
            cols = [c[0] for c in cursor.description]
            out = dict(zip(cols, out_row))

        conn.commit()
        return {"result_rows": result_rows, "out": out}
    except Exception as e:
        conn.rollback()
        raise HTTPException(status_code=400, detail=f"Procedure error: {e}")
    finally:
        try:
            cursor.close()
        except Exception:
            pass
        conn.close()


@router.get("/loyalty_level/{user_id}")
def loyalty_level(user_id: int, current_user=Depends(auth.get_current_user)):
    # allow admin or the user themselves
    if not (getattr(current_user, "user_type", None) == "admin" or getattr(current_user, "user_id", None) == user_id):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized")

    conn = engine.raw_connection()
    try:
        cursor = conn.cursor()
        cursor.execute("SELECT GetUserLoyaltyLevel(%s) as loyalty_level", (user_id,))
        row = cursor.fetchone()
        if not row:
            return {"loyalty_level": None}
        return {"loyalty_level": row[0]}
    finally:
        try:
            cursor.close()
        except Exception:
            pass
        conn.close()
