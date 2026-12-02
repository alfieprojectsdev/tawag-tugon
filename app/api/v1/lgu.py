from typing import List, Any
from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import OAuth2PasswordRequestForm
from sqlmodel import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.api import deps
from app.core import security
from app.db.session import get_session
from app.models.tenant import Tenant
from app.models.contact import Contact
from app.models.user import User
from pydantic import BaseModel

router = APIRouter()

class Token(BaseModel):
    access_token: str
    token_type: str

@router.post("/login", response_model=Token)
async def login_access_token(
    form_data: OAuth2PasswordRequestForm = Depends(),
    session: AsyncSession = Depends(get_session)
) -> Any:
    # OAuth2 uses 'username' by default, but we treat it as the email
    statement = select(User).where(User.email == form_data.username)
    result = await session.execute(statement)
    user = result.scalar_one_or_none()
    
    # Actually enforce the password check using your security context
    if not user or not security.verify_password(form_data.password, user.hashed_password):
        raise HTTPException(status_code=400, detail="Incorrect email or password")
    
    # Generate the JWT
    access_token = security.create_access_token(subject=user.email)
    return {
        "access_token": access_token,
        "token_type": "bearer",
    }

@router.get("/contacts", response_model=List[Contact])
async def read_contacts(
    session: AsyncSession = Depends(get_session),
    current_user: User = Depends(deps.get_current_user)
) -> Any:
    statement = select(Contact).where(Contact.tenant_id == current_user.tenant_id)
    result = await session.execute(statement)
    return result.scalars().all()

@router.post("/contacts", response_model=Contact)
async def create_contact(
    *,
    session: AsyncSession = Depends(get_session),
    contact_in: Contact,
    current_user: User = Depends(deps.get_current_user)
) -> Any:
    contact = Contact.model_validate(contact_in, update={"tenant_id": current_user.tenant_id})
    session.add(contact)
    await session.commit()
    await session.refresh(contact)
    return contact

@router.put("/tenant", response_model=Tenant)
async def update_tenant(
    *,
    session: AsyncSession = Depends(get_session),
    tenant_in: Tenant,
    current_user: User = Depends(deps.get_current_user)
) -> Any:
    if current_user.tenant_id != tenant_in.id:
        raise HTTPException(status_code=403, detail="Not enough permissions")
        
    statement = select(Tenant).where(Tenant.id == tenant_in.id)
    result = await session.execute(statement)
    tenant = result.scalar_one_or_none()
    
    if not tenant:
        raise HTTPException(status_code=404, detail="Tenant not found")
    
    tenant_data = tenant_in.model_dump(exclude_unset=True)
    for key, value in tenant_data.items():
        setattr(tenant, key, value)
    
    session.add(tenant)
    await session.commit()
    await session.refresh(tenant)
    return tenant
