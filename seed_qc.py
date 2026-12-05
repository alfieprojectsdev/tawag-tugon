import asyncio
import logging
from sqlmodel import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import sessionmaker
from app.db.session import engine
from app.models.tenant import Tenant
from app.models.contact import Contact
from app.models.user import User
from app.core.security import get_password_hash

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

async def seed_qc_data():
    async_session = sessionmaker(
        engine, class_=AsyncSession, expire_on_commit=False
    )
    async with async_session() as session:
        # Check if qc tenant already exists
        statement = select(Tenant).where(Tenant.slug == "qc")
        result = await session.execute(statement)
        qc_tenant = result.scalar_one_or_none()
        
        if not qc_tenant:
            logger.info("Creating 'qc' Tenant...")
            qc_tenant = Tenant(
                name="Quezon City",
                slug="qc",
                primary_color="#0033A0",
                is_active=True
            )
            session.add(qc_tenant)
            await session.commit()
            await session.refresh(qc_tenant)
            logger.info(f"Created QC tenant with ID: {qc_tenant.id}")
        else:
            logger.info(f"QC tenant already exists with ID: {qc_tenant.id}")

        # Check if admin user exists
        statement = select(User).where(User.email == "admin@qc.gov.ph")
        result = await session.execute(statement)
        admin_user = result.scalar_one_or_none()

        if not admin_user:
            logger.info("Creating admin user...")
            new_user = User(
                email="admin@qc.gov.ph",
                hashed_password=get_password_hash("your_password"),
                role="admin",
                tenant_id=qc_tenant.id
            )
            session.add(new_user)
            await session.commit()
            logger.info("Created admin user 'admin@qc.gov.ph' with password 'your_password'.")
        else:
            logger.info("Admin user already exists.")

        # Verified QC / Metro Manila hotlines as of 2026. Landlines carry the
        # (02) area code + NTC 8-digit format so mobile dialing works as-is.
        # An optional 5th item is the PBX local, auto-dialed after the trunkline;
        # 3/5-digit hotlines are dialable verbatim. Higher priority = shown
        # first in the mobile directory.
        verified_contacts = [
            ("National Emergency Hotline", "911", "Emergency", 100),
            ("QC Helpline", "122", "Emergency", 95),
            ("Emergency Operations Center (Landline)", "(02) 8988-4242", "Emergency", 94, "8038"),
            ("Emergency Operations Center (Smart)", "0947-885-9929", "Emergency", 93),
            ("Emergency Operations Center (Globe)", "0977-031-2892", "Emergency", 92),
            ("QC EMS / Search & Rescue (Smart)", "0947-884-7498", "Rescue", 91),
            ("QC EMS / Search & Rescue (Landline)", "(02) 8928-4396", "Rescue", 90),
            ("Emergency Operations Center (Landline 2)", "(02) 8927-5914", "Emergency", 89),
            ("Philippine Red Cross", "143", "Medical", 88),
            ("QC Police District (QCPD)", "(02) 8925-8326", "Police", 85),
            ("QC Fire District", "(02) 8330-2344", "Fire", 80),
            ("MMDA (Traffic & Road Emergencies)", "136", "Traffic", 60),
            ("Bantay Bata (Child Protection)", "163", "Social Welfare", 55),
            ("Barangay San Vicente Hotline (Smart)", "0961-955-2092", "Barangay", 52),
            ("Barangay San Vicente Hotline (Globe)", "0954-477-0593", "Barangay", 51),
            ("Barangay San Vicente Hall", "(02) 8523-9330", "Barangay", 50),
            ("Meralco (Power Outages)", "16211", "Utility", 30),
            ("Manila Water (24/7 Hotline)", "1627", "Utility", 25),
            ("PLDT Customer Service", "(02) 8888-8171", "Utility", 20),
        ]

        # Clean-slate reseed: drop this tenant's existing contacts so stale
        # test entries (fake numbers, outdated 7-digit landlines) never
        # survive into a demo.
        statement = select(Contact).where(Contact.tenant_id == qc_tenant.id)
        result = await session.execute(statement)
        for old_contact in result.scalars().all():
            await session.delete(old_contact)
        await session.commit()

        # Short lines shown under a number in the app.
        notes = {
            "163": "Listed hours 7 AM to 7 PM",
            "(02) 8888-8171": "Works from any network",
            "(02) 8927-5914": "Try this if the first landline is busy",
            "0961-955-2092": "Emergencies and complaints",
            "0954-477-0593": "Emergencies and complaints",
        }

        logger.info("Seeding %d verified QC contacts...", len(verified_contacts))
        for name, phone_number, category, priority, *local in verified_contacts:
            session.add(Contact(
                name=name,
                phone_number=phone_number,
                extension=local[0] if local else None,
                note=notes.get(phone_number),
                category=category,
                priority=priority,
                protocol="tel",
                tenant_id=qc_tenant.id
            ))

        await session.commit()
        logger.info("Verified QC contacts seeded.")

if __name__ == "__main__":
    asyncio.run(seed_qc_data())
