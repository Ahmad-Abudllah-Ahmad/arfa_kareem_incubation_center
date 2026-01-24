import jwt
import requests
from django.conf import settings
from django.contrib.auth import get_user_model
from django.contrib.auth.models import Group
from django.utils.translation import gettext_lazy as _
from rest_framework import authentication
from rest_framework import exceptions

User = get_user_model()

class SupabaseAuthentication(authentication.BaseAuthentication):
    def authenticate(self, request):
        auth_header = request.headers.get('Authorization')
        if not auth_header:
            return None

        try:
            # Expected format: "Bearer <token>"
            token_type, token = auth_header.split()
            if token_type.lower() != 'bearer':
                return None
        except ValueError:
            return None

        try:
            # Decode the token using the Supabase JWT secret
            # Using verify=True and algorithms=['HS256'] since Supabase normally signs with HS256 by default 
            # (unless custom configured, but standard keys are HS256).
            # The SECRET_KEY from Supabase is typically used for this verification.
            
            # NOTE: For "service_role" tokens, the signature will be valid, but we should be careful. 
            # Public/anon keys are also HS256 signed.
            # We strictly want to identify the USER here.
            
            # If verify_signature is True, ensure you have the correct SUPABASE_JWT_SECRET manually set or use the API Key.
            # Supabase API keys (anon/service) are standard JWTs signed with the project secret.
            # Ideally, we should use the Project JWT Secret which is distinct from the API Key strings themselves,
            # but typically SUPABASE_SERVICE_ROLE_KEY contains the secret embedded or is signed by it.
            # Ideally, user provides SUPABASE_JWT_SECRET in .env.
            # For now, we will assume standard decoding with the project secret if available, 
            # OR we can inspect the payload without verification if we trust external gateway 
            # (NOT RECOMMENDED for middleware unless behind valid gateway).
            
            # Best Practice: Verify against the Project Secret (which matches the one used to sign Anon/Service keys).
            # In many setups, the `SUPABASE_SERVICE_ROLE_KEY` is a JWT signed by that secret. 
            # We can't extract the secret FROM the token easily without knowing it.
            # We will try to rely on `SUPABASE_JWT_SECRET` being in settings if possible, else we might have to skip strict verify
            # OR assume the user set it up.
            # Given instructions: "Verify JWT using Supabase JWKS" (Option A from prompt for RS256) OR "HS256 with secret".
            # Supabase defaults to HS256. JWKS is for RS256 (custom Auth0 etc. or newer Supabase setups).
            
            # Let's try simple decoding first assuming Supabase passes `sub` correctly.
            
            payload = jwt.decode(
                token,
                settings.SUPABASE_JWT_SECRET,
                algorithms=['HS256'],
                audience='authenticated' # Verify audience is 'authenticated' for logged in users
            )
        except Exception as e:
            # If no secret provided or sync fail, try unverified decoding strictly for dev/demo if allowed 
            # (strongly discouraged but useful if secret missing)
            # OR checks JWKS if RS256
            if not getattr(settings, 'SUPABASE_JWT_SECRET', None):
                # Fallback: decode unverified to get subject (INSECURE - for dev only loop if needed)
                # But we should fail safe.
                msg = f'Invalid token or missing configuration: {str(e)}'
                raise exceptions.AuthenticationFailed(msg)
            raise exceptions.AuthenticationFailed('Invalid token')

        user_id = payload.get('sub')
        email = payload.get('email')
        
        if not user_id:
            raise exceptions.AuthenticationFailed('Token contained no user_id')

        # Get or Create Django User
        try:
            user, created = User.objects.get_or_create(username=user_id)
            if created:
                user.email = email
                user.set_unusable_password()
                user.save()
                
                # Optional: Assign group based on app_metadata or user_metadata if needed
                
        except Exception as e:
            raise exceptions.AuthenticationFailed('User retrieval failed')

        return (user, token)
