#include "Touch.hpp"
extern "C" int PhoneCoordinate(double point,double extent,int pixels){
 return PhoneContacts::scale(point,extent,pixels);
}
