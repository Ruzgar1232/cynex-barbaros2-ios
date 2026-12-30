// Cynex: mobil arayuzun bekledigi python fonksiyonlari (app, player, systemSetting, wndMgr)
#include "../../../client/source/UserInterface/StdAfx.h"
#include "../../../client/source/UserInterface/PythonPlayer.h"
#include "../../platform/CynexPlatform.h"
#include "../CynexMobileUI.h"
#include "CynexTouch_mobile.h"

#ifdef CYNEX_IOS
extern "C" unsigned PhoneInputEpoch();
extern "C" void PhoneHudMic(int visible);
static PyObject* appPhoneEpoch(PyObject*,PyObject*){return Py_BuildValue("I",PhoneInputEpoch());}
static PyObject* appPhoneHud(PyObject*,PyObject* args){
 int visible;
 if(!PyTuple_GetInteger(args,0,&visible)) return Py_BuildException();
 PhoneHudMic(visible);
 return Py_BuildNone();
}
#endif
namespace
{
	const float TOUCH_SIZE_MIN = 80.0f;
	const float TOUCH_SIZE_MAX = 560.0f;

	float Clamp(float v, float lo, float hi)
	{
		return v < lo ? lo : (v > hi ? hi : v);
	}

	// Cynex: boy 0 = otomatik, aksi halde sinir icinde
	float ClampTouchSize(float v)
	{
		return v <= 0.0f ? 0.0f : Clamp(v, TOUCH_SIZE_MIN, TOUCH_SIZE_MAX);
	}

	// ------------------------------------------------------------------ app
	PyObject* appIsMobile(PyObject* poSelf, PyObject* poArgs)
	{
		return Py_BuildValue("i", 1);
	}

	PyObject* appGetTouchCount(PyObject* poSelf, PyObject* poArgs)
	{
		return Py_BuildValue("i", CynexTouch_GetActiveCount());
	}

	// Cynex: (kimlik, x, y) arayuz koordinati; yoksa None
	PyObject* appGetTouchPoint(PyObject* poSelf, PyObject* poArgs)
	{
		int iIndex;
		if (!PyTuple_GetInteger(poArgs, 0, &iIndex))
			return Py_BuildException();
		int iID, iX, iY, iRegion;
		if (!CynexTouch_GetActive(iIndex, &iID, &iX, &iY, &iRegion))
			return Py_BuildNone();
		return Py_BuildValue("(iii)", iID, iX, iY);
	}

	// Cynex: (kimlik, x, y, bolge) - bolge: 0 oyun alani, 1 arayuz, 2 dokunmayi kendisi okuyan pencere
	PyObject* appGetTouchPointEx(PyObject* poSelf, PyObject* poArgs)
	{
		int iIndex;
		if (!PyTuple_GetInteger(poArgs, 0, &iIndex))
			return Py_BuildException();
		int iID, iX, iY, iRegion;
		if (!CynexTouch_GetActive(iIndex, &iID, &iX, &iY, &iRegion))
			return Py_BuildNone();
		return Py_BuildValue("(iiii)", iID, iX, iY, iRegion);
	}

	PyObject* appSetIkiDokunusKapisi(PyObject* poSelf, PyObject* poArgs)
	{
		int iEnable = 0;
		PyTuple_GetInteger(poArgs, 0, &iEnable);
		CynexTouch_SetDoubleTapGate(iEnable != 0);
		return Py_BuildNone();
	}

	PyObject* appVibrate(PyObject* poSelf, PyObject* poArgs)
	{
		int iMs = 30;
		PyTuple_GetInteger(poArgs, 0, &iMs);
		if (iMs > 0)
			CynexPlatform_Vibrate(iMs);
		return Py_BuildNone();
	}

	PyObject* appOpenURL(PyObject* poSelf, PyObject* poArgs)
	{
		char* szURL;
		if (!PyTuple_GetString(poArgs, 0, &szURL))
			return Py_BuildException();
		CynexPlatform_OpenURL(szURL);
		return Py_BuildNone();
	}

	PyObject* appShowKeyboard(PyObject* poSelf, PyObject* poArgs)
	{
		int iShow = 1;
		PyTuple_GetInteger(poArgs, 0, &iShow);
		CynexPlatform_ShowKeyboard(iShow);
		return Py_BuildNone();
	}

	// Cynex: platformda bildirim kanali yok - bos
	PyObject* appShowNotification(PyObject* poSelf, PyObject* poArgs)
	{
		return Py_BuildNone();
	}

	PyObject* appCancelNotification(PyObject* poSelf, PyObject* poArgs)
	{
		return Py_BuildNone();
	}

	// ------------------------------------------------------------------ player
	PyObject* playerMoveToDirection(PyObject* poSelf, PyObject* poArgs)
	{
		float fRot;
		if (!PyTuple_GetFloat(poArgs, 0, &fRot))
			return Py_BuildException();
		CPythonPlayer::Instance().CynexMoveToDirection(fRot);
		return Py_BuildNone();
	}

	// Cynex: barbaros'ta serbest kamera kipi yok
	PyObject* playerIsCameraMode(PyObject* poSelf, PyObject* poArgs)
	{
		return Py_BuildValue("i", 0);
	}

	// ------------------------------------------------------------------ systemSetting
	PyObject* ReturnFloat(float v) { return Py_BuildValue("f", v); }

	bool ArgFloat(PyObject* poArgs, float* pv)
	{
		if (PyTuple_GetFloat(poArgs, 0, pv))
			return true;
		int i;
		if (PyTuple_GetInteger(poArgs, 0, &i))
		{
			*pv = (float)i;
			return true;
		}
		return false;
	}

#define CYNEX_FLOAT_SETTING(getName, setName, field, lo, hi) \
	PyObject* getName(PyObject* poSelf, PyObject* poArgs) { return ReturnFloat(CynexTouch_Config().field); } \
	PyObject* setName(PyObject* poSelf, PyObject* poArgs) \
	{ \
		float v; \
		if (!ArgFloat(poArgs, &v)) \
			return Py_BuildException(); \
		CynexTouch_Config().field = Clamp(v, lo, hi); \
		CynexTouch_SaveConfig(); \
		return Py_BuildNone(); \
	}

	CYNEX_FLOAT_SETTING(sysGetJoystickDeadZone, sysSetJoystickDeadZone, deadZone, 0.0f, 0.9f)
	PyObject* sysGetCameraReturnPitch(PyObject* poSelf, PyObject* poArgs) { return ReturnFloat(CynexTouch_Config().returnPitch); }

	// Cynex: yeni egim hemen gorunsun
	PyObject* sysSetCameraReturnPitch(PyObject* poSelf, PyObject* poArgs)
	{
		float v;
		if (!ArgFloat(poArgs, &v))
			return Py_BuildException();
		CynexTouch_Config().returnPitch = Clamp(v, -10.0f, 80.0f);
		CynexTouch_SaveConfig();
		CynexTouch_StartCameraReturn();
		return Py_BuildNone();
	}
	CYNEX_FLOAT_SETTING(sysGetCameraDragSens, sysSetCameraDragSens, dragSens, 0.1f, 5.0f)
	CYNEX_FLOAT_SETTING(sysGetPinchZoomSens, sysSetPinchZoomSens, pinchSens, 0.1f, 5.0f)
#undef CYNEX_FLOAT_SETTING

	PyObject* sysGetJoystickSize(PyObject* poSelf, PyObject* poArgs) { return ReturnFloat(CynexTouch_Config().joystickSize); }
	PyObject* sysGetAttackButtonSize(PyObject* poSelf, PyObject* poArgs) { return ReturnFloat(CynexTouch_Config().attackSize); }

	PyObject* sysSetJoystickSize(PyObject* poSelf, PyObject* poArgs)
	{
		float v;
		if (!ArgFloat(poArgs, &v))
			return Py_BuildException();
		CynexTouch_Config().joystickSize = ClampTouchSize(v);
		CynexTouch_SaveConfig();
		return Py_BuildNone();
	}

	PyObject* sysSetAttackButtonSize(PyObject* poSelf, PyObject* poArgs)
	{
		float v;
		if (!ArgFloat(poArgs, &v))
			return Py_BuildException();
		CynexTouch_Config().attackSize = ClampTouchSize(v);
		CynexTouch_SaveConfig();
		return Py_BuildNone();
	}

	PyObject* sysGetTouchSizeLimits(PyObject* poSelf, PyObject* poArgs)
	{
		return Py_BuildValue("(ff)", TOUCH_SIZE_MIN, TOUCH_SIZE_MAX);
	}

	PyObject* sysIsMobileHud(PyObject* poSelf, PyObject* poArgs)
	{
		return Py_BuildValue("i", CynexTouch_Config().mobileHud ? 1 : 0);
	}

	PyObject* sysSetMobileHud(PyObject* poSelf, PyObject* poArgs)
	{
		int iEnable;
		if (!PyTuple_GetInteger(poArgs, 0, &iEnable))
			return Py_BuildException();
		CynexTouch_Config().mobileHud = iEnable ? 1 : 0;
		CynexTouch_SaveConfig();
		return Py_BuildNone();
	}

	PyObject* sysIsCameraReturn(PyObject* poSelf, PyObject* poArgs)
	{
		return Py_BuildValue("i", CynexTouch_Config().cameraReturn ? 1 : 0);
	}

	PyObject* sysSetCameraReturn(PyObject* poSelf, PyObject* poArgs)
	{
		int iEnable;
		if (!PyTuple_GetInteger(poArgs, 0, &iEnable))
			return Py_BuildException();
		CynexTouch_Config().cameraReturn = iEnable ? 1 : 0;
		CynexTouch_SaveConfig();
		return Py_BuildNone();
	}
}

// Cynex: klavye yon tuslari ile ayni denetimler, yon serbest aci
bool CPythonPlayer::CynexMoveToDirection(float fDirRot)
{
	if (NEW_CancelFishing())
		return false;
	if (!__CanMove())
		return false;
	return NEW_MoveToDirection(fmod(fDirRot + 360.0f, 360.0f));
}

void CynexMobile_InitPythonModules()
{
	static PyMethodDef s_appMethods[] =
	{
		{ "IsMobile",				appIsMobile,				METH_VARARGS },
#ifdef CYNEX_IOS
  { "PhoneInputEpoch", appPhoneEpoch, METH_VARARGS },
  { "PhoneHudMic", appPhoneHud, METH_VARARGS },
#endif
		{ "GetTouchCount",			appGetTouchCount,			METH_VARARGS },
		{ "GetTouchPoint",			appGetTouchPoint,			METH_VARARGS },
		{ "GetTouchPointEx",		appGetTouchPointEx,			METH_VARARGS },
		{ "SetIkiDokunusKapisi",	appSetIkiDokunusKapisi,		METH_VARARGS },
		{ "Vibrate",				appVibrate,					METH_VARARGS },
		{ "OpenURL",				appOpenURL,					METH_VARARGS },
		{ "ShowKeyboard",			appShowKeyboard,			METH_VARARGS },
		{ "ShowNotification",		appShowNotification,		METH_VARARGS },
		{ "CancelNotification",		appCancelNotification,		METH_VARARGS },
		{ NULL, NULL, 0 },
	};
	PyObject* poApp = Py_InitModule("app", s_appMethods);
	PyModule_AddIntConstant(poApp, "IS_MOBILE", 1);
	PyModule_AddIntConstant(poApp, "TOUCH_API_VERSION", 2);

	static PyMethodDef s_playerMethods[] =
	{
		{ "MoveToDirection",		playerMoveToDirection,		METH_VARARGS },
		{ "IsCameraMode",			playerIsCameraMode,			METH_VARARGS },
		{ NULL, NULL, 0 },
	};
	Py_InitModule("player", s_playerMethods);

	static PyMethodDef s_systemMethods[] =
	{
		{ "IsMobileHud",			sysIsMobileHud,				METH_VARARGS },
		{ "SetMobileHud",			sysSetMobileHud,			METH_VARARGS },
		{ "GetJoystickDeadZone",	sysGetJoystickDeadZone,		METH_VARARGS },
		{ "SetJoystickDeadZone",	sysSetJoystickDeadZone,		METH_VARARGS },
		{ "GetJoystickSize",		sysGetJoystickSize,			METH_VARARGS },
		{ "SetJoystickSize",		sysSetJoystickSize,			METH_VARARGS },
		{ "GetAttackButtonSize",	sysGetAttackButtonSize,		METH_VARARGS },
		{ "SetAttackButtonSize",	sysSetAttackButtonSize,		METH_VARARGS },
		{ "GetTouchSizeLimits",		sysGetTouchSizeLimits,		METH_VARARGS },
		{ "GetCameraReturnPitch",	sysGetCameraReturnPitch,	METH_VARARGS },
		{ "SetCameraReturnPitch",	sysSetCameraReturnPitch,	METH_VARARGS },
		{ "IsCameraReturn",			sysIsCameraReturn,			METH_VARARGS },
		{ "SetCameraReturn",		sysSetCameraReturn,			METH_VARARGS },
		{ "GetCameraDragSens",		sysGetCameraDragSens,		METH_VARARGS },
		{ "SetCameraDragSens",		sysSetCameraDragSens,		METH_VARARGS },
		{ "GetPinchZoomSens",		sysGetPinchZoomSens,		METH_VARARGS },
		{ "SetPinchZoomSens",		sysSetPinchZoomSens,		METH_VARARGS },
		{ NULL, NULL, 0 },
	};
	Py_InitModule("systemSetting", s_systemMethods);

	CynexWndMgr_InitMobile();
}
