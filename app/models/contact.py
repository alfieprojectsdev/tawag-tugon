from typing import Optional
from sqlmodel import Field, SQLModel, Relationship
from app.models.base import Base

class Contact(Base, table=True):
    name: str = Field(index=True)
    # Trunkline or direct number as shown to the user, e.g. "(02) 8988-4242".
    phone_number: str
    # PBX local/extension, e.g. "8038". The app dials the trunkline, waits
    # `ext_pauses` pauses after the call connects, then sends the local as
    # touch tones, so the caller never has to ask an operator for it.
    extension: Optional[str] = Field(default=None, description="Local number behind the trunkline")
    ext_pauses: int = Field(
        default=2,
        description="Dialer pauses (~3 s each) before sending the local; 0 = dialer asks before sending",
    )
    note: Optional[str] = Field(default=None, description="Short line shown under the number, e.g. hours")
    avatar_url: Optional[str] = None
    category: Optional[str] = Field(default="S", description="E.g., Police, Fire, Medical, Other")
    priority: int = Field(default=0, description="Higher number means higher priority")

    tenant_id: Optional[int] = Field(default=None, foreign_key="tenant.id")
    tenant: Optional["Tenant"] = Relationship(back_populates="contacts")
