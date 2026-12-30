cmake_minimum_required(VERSION 3.1)
project(harbour-routes VERSION 0.3.0 LANGUAGES CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} -pie")
set(CMAKE_CXX_STANDARD 14)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt5 COMPONENTS Core Network Qml Quick Sql Positioning Multimedia REQUIRED)
find_package(PkgConfig REQUIRED)
pkg_check_modules(SAILFISHAPP REQUIRED sailfishapp keepalive)

add_executable(harbour-routes src/main.cpp src/mapsforge.cpp src/mapsforge.h src/maps.cpp src/maps.h src/mapview.cpp src/mapview.h src/tracker.h src/tracker.cpp src/exchange.h)

target_link_libraries(harbour-routes
    Qt5::Core Qt5::Network z Qt5::Qml Qt5::Quick Qt5::Sql Qt5::Positioning Qt5::Multimedia
    ${SAILFISHAPP_LIBRARIES}
)
target_include_directories(harbour-routes PRIVATE ${SAILFISHAPP_INCLUDE_DIRS})


install(TARGETS harbour-routes RUNTIME DESTINATION bin)
install(DIRECTORY qml DESTINATION share/harbour-routes)
install(FILES harbour-routes.desktop DESTINATION share/applications)
install(FILES icons/86x86/harbour-routes.png DESTINATION share/icons/hicolor/86x86/apps)
install(FILES icons/108x108/harbour-routes.png DESTINATION share/icons/hicolor/108x108/apps)
install(FILES icons/128x128/harbour-routes.png DESTINATION share/icons/hicolor/128x128/apps)
install(FILES icons/172x172/harbour-routes.png DESTINATION share/icons/hicolor/172x172/apps)
