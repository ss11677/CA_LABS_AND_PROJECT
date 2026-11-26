#include <iostream>
using namespace std;

int main(){
    int i = 0;
    int j = 0;
    int k = 0;
    j = ++i;
    k = i++;
    cout<< i<< " " <<j<< " " << k<< endl;
}